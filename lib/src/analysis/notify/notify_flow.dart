// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:fiber_app_lints/src/analysis/notify/flow_run.dart';
import 'package:fiber_app_lints/src/analysis/notify/flow_state.dart';
import 'package:fiber_app_lints/src/analysis/notify/inline.dart';
import 'package:fiber_app_lints/src/analysis/notify/member_summary.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_members.dart';

/// Where the notifies of a provider run, path by path: the ones that tell
/// the view nothing new, and the ones that run again and again in a loop.
///
/// `notifyListeners()` is synchronous: the first one of a turn evaluates
/// every `ProviderBuilder` at once, the next ones of the same turn wait for
/// the next frame. Between two notifies with no `await` in between, the
/// view has not been built yet, so it only ever shows the last one: the
/// first is wasted work. An `await` lets a frame pass, so a notify before
/// it, such as the one that shows a loader, is shown.
///
/// Each method of the provider, and each closure that runs later, such as
/// the one of `listen`, is read on every path: `if`, `switch`, `try`,
/// `return`, loops, `await`. A call to a member of the file counts for what
/// that member does before its first `await`.
///
/// ```dart
/// final flow = NotifyFlow.of(members);
/// flow.repeated; // the notifies with nothing new since the last one
/// flow.followed; // the notifies another one always follows
/// flow.looping; // the notifies that run once per turn of a loop
/// ```
final class NotifyFlow {
  static final Expando<NotifyFlow> _flows = Expando<NotifyFlow>('notify flow');

  /// The provider, with the code of its file it calls.
  final ProviderMembers members;

  /// The notifies that run with nothing changed and no `await` since the
  /// previous notify, on every path.
  final List<MethodInvocation> repeated = <MethodInvocation>[];

  /// The notifies that another notify follows on every path, before any
  /// `await` and before the method ends.
  final List<MethodInvocation> followed = <MethodInvocation>[];

  /// The notifies, and the calls to members that notify, that a loop runs
  /// again with no `await` in between.
  final List<AstNode> looping = <AstNode>[];
  final Map<Element, MemberSummary> _summaries = <Element, MemberSummary>{};

  NotifyFlow._(this.members) {
    for (final body in _rootsOf(members.provider.declaration)) {
      _readRoot(body);
    }
  }

  /// The flow of the provider of [members], read once per provider.
  factory NotifyFlow.of(ProviderMembers members) => _flows[members.provider.declaration] ??= NotifyFlow._(members);

  /// Whether [node], a call to a member of the file, notifies before its
  /// first `await` on at least one path.
  bool mayNotify(AstNode node) {
    final callee = members.calleeOf(node);
    return callee != null && summaryOf(callee).isPossiblyNotifying;
  }

  /// Whether [node], a call to a member of the file, notifies on every
  /// path before its first `await`.
  bool alwaysNotifies(AstNode node) {
    final callee = members.calleeOf(node);
    return callee != null && summaryOf(callee).isFollowing;
  }

  void _readRoot(FunctionBody body) {
    final first = FlowRun(flow: this, isRoot: true, ignored: const <MethodInvocation>[]);
    first.read(body: body, start: FlowState.start);
    for (final entry in first.seen.entries) {
      final status = entry.value;
      if (!first.inLoop.contains(entry.key) && status.isPossiblyNotified && !status.isPossiblyFresh) {
        repeated.add(entry.key);
      }
    }
    for (final node in first.repeats) {
      if (!looping.contains(node)) {
        looping.add(node);
      }
    }
    final second = FlowRun(flow: this, isRoot: true, ignored: repeated);
    second.read(body: body, start: FlowState.start);
    for (final notify in second.seen.keys) {
      if (!second.inLoop.contains(notify) && !second.escaped.contains(notify) && !repeated.contains(notify)) {
        followed.add(notify);
      }
    }
  }

  /// What [member], a member of the file, does where it is called, read
  /// once per member.
  MemberSummary summaryOf(Element member) {
    final known = _summaries[member];
    if (known != null) return known;
    _summaries[member] = MemberSummary.unknown;
    final body = members.bodies[member];
    if (body == null) return _summaries[member] = MemberSummary.none;
    final sentinel = Object();
    final fromNotified = FlowRun(flow: this, isRoot: false, ignored: const <MethodInvocation>[]);
    fromNotified.read(
      body: body,
      start: FlowState(
        isReachable: true,
        isPossiblyNotified: true,
        isPossiblyFresh: false,
        pending: <Object>[sentinel],
      ),
    );
    final fromFresh = FlowRun(flow: this, isRoot: false, ignored: const <MethodInvocation>[]);
    fromFresh.read(
      body: body,
      start: FlowState(
        isReachable: true,
        isPossiblyNotified: false,
        isPossiblyFresh: true,
        pending: <Object>[sentinel],
      ),
    );
    return _summaries[member] = MemberSummary(
      isFollowing: !fromFresh.escaped.contains(sentinel) && fromFresh.exit.isReachable,
      afterNotified: fromNotified.exit,
      afterFresh: fromFresh.exit,
      isChanging: fromFresh.isChanging || fromNotified.isChanging,
      isPossiblyNotifying: fromFresh.isPossiblyNotifying,
    );
  }

  /// The bodies read on their own: the methods and constructors of the
  /// provider, and the closures in them that run later.
  static List<FunctionBody> _rootsOf(ClassDeclaration provider) {
    final roots = <FunctionBody>[];
    for (final member in provider.body.members) {
      final body = switch (member) {
        MethodDeclaration() => member.body,
        ConstructorDeclaration() => member.body,
        _ => null,
      };
      if (body != null) {
        roots.add(body);
      }
      final closures = _LaterClosures();
      member.accept(closures);
      roots.addAll(closures.found);
    }
    return roots;
  }

  /// Whether [closure] runs where it is written, before the code after it.
  static bool runsOnTheSpot(FunctionExpression closure) =>
      Inline.runsOnTheSpot(closure) && !closure.body.isAsynchronous;
}

/// The closures of a member that run later, nested ones included.
final class _LaterClosures extends RecursiveAstVisitor<void> {
  final List<FunctionBody> found = <FunctionBody>[];

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (!NotifyFlow.runsOnTheSpot(node)) {
      found.add(node.body);
    }
    super.visitFunctionExpression(node);
  }

  @override
  void visitFunctionDeclarationStatement(FunctionDeclarationStatement node) {
    found.add(node.functionDeclaration.functionExpression.body);
    node.functionDeclaration.functionExpression.body.accept(this);
  }
}
