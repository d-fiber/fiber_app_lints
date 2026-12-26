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

import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/disposal/disposed_guard.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_members.dart';
import 'package:fiber_app_lints/src/analysis/provider/state_change.dart';
import 'package:fiber_app_lints/src/rules/base/file_scope.dart';
import 'package:fiber_app_lints/src/rules/base/scoped_rule.dart';
import 'package:fiber_lint/rule_kit.dart';

/// A warning on a write of the state, or a `notifyListeners()`, that a
/// provider runs after an `await` without checking `isDisposed` first.
///
/// While the provider awaits, the user can leave the screen: the provider
/// is disposed, what it writes is lost and `notifyListeners()` throws. A
/// check of `isDisposed` right after the `await` stops the method in time.
/// Only the awaits of the method count, not those of a closure inside it;
/// the body of an `await for` runs after an await too.
///
/// Bad, then good:
///
/// ```dart
/// Future<void> refresh() async {
///   final tasks = await _tasks.load();
///   state.tasks = tasks;
///   notifyListeners();
/// }
///
/// Future<void> refresh() async {
///   final tasks = await _tasks.load();
///   if (isDisposed) {
///     return;
///   }
///   state.tasks = tasks;
///   notifyListeners();
/// }
/// ```
///
/// A callback that runs later, given to `then`, `catchError`,
/// `whenComplete` or `timeout` of a `Future`, to a `Timer` or to
/// `Future.delayed`, is checked the same way from its first line:
///
/// ```dart
/// _tasks.load().then((tasks) {
///   if (isDisposed) {
///     return;
///   }
///   state.tasks = tasks;
///   notifyListeners();
/// });
/// ```
///
/// The callback of `listen` is left alone: `.store(this)` cancels the
/// subscription with the provider.
///
/// `if (!isDisposed) { ... }` around the write counts as a check too. A call
/// to a member of the file that writes the state or notifies, such as
/// `_apply(tasks)`, counts as a write. One await is reported once, on the
/// first write after it.
final class DisposedAfterAwait extends ScopedRule {
  /// The diagnostic.
  static const LintCode code = LintCode(
    'disposed_after_await',
    'The provider may be disposed by the time this runs.',
    correctionMessage:
        'Add if (isDisposed) return; after the await, or at the start of the '
        'callback that runs later.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  DisposedAfterAwait()
    : super(
        code: code,
        scope: FileScope.lib,
        description:
            'A provider checks disposed after an await, before it writes its '
            'state or notifies.',
      );

  @override
  void registerIn({required RuleVisitorRegistry registry, required RuleContext context}) =>
      registry.addClassDeclaration(this, _Visitor(rule: this, context: context));
}

/// Reports the writes that break [DisposedAfterAwait].
final class _Visitor extends RuleVisitor<DisposedAfterAwait> {
  _Visitor({required super.rule, required super.context});

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final element = node.declaredFragment?.element;
    if (element == null || !ProviderFile.isProvider(element)) return;
    final unit = node.parent;
    final changes = StateChange(_statesOf(element));
    ProviderMembers? members;
    if (unit is CompilationUnit) {
      for (final provider in ProviderFile.providersOf(unit)) {
        if (identical(provider.declaration, node)) {
          members = ProviderMembers(provider: provider, unit: unit);
        }
      }
    }
    final writes = _Writes(changes: changes, members: members);
    node.body.accept(writes);
    final reported = <AstNode>{};
    for (final write in writes.nodes) {
      final unguarded = DisposedGuard.before(write);
      if (unguarded != null && reported.add(unguarded.node)) {
        rule.reportAtNode(write);
      }
    }
  }

  static Set<InterfaceElement> _statesOf(ClassElement provider) {
    for (final type in provider.allSupertypes) {
      final state = type.typeArguments.isEmpty ? null : type.typeArguments.first.element;
      if (type.element.name == 'ProviderNotifier' &&
          ProviderFile.isFramework(type.element) &&
          state is InterfaceElement) {
        return <InterfaceElement>{
          state,
          for (final supertype in state.allSupertypes)
            if (!ProviderFile.isFramework(supertype.element)) supertype.element,
        };
      }
    }
    return const <InterfaceElement>{};
  }
}

/// The writes of the state and the notifies of a provider, with the calls
/// to the members of its file that do one.
final class _Writes extends RecursiveAstVisitor<void> {
  final StateChange changes;
  final ProviderMembers? members;
  final List<AstNode> nodes = <AstNode>[];
  final Map<Element, bool> _writing = <Element, bool>{};

  _Writes({required this.changes, required this.members});

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    _add(node);
    super.visitAssignmentExpression(node);
  }

  @override
  void visitPrefixExpression(PrefixExpression node) {
    _add(node);
    super.visitPrefixExpression(node);
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    _add(node);
    super.visitPostfixExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (ProviderMembers.isNotify(node)) {
      nodes.add(node);
    } else {
      _add(node);
    }
    super.visitMethodInvocation(node);
  }

  void _add(AstNode node) {
    if (changes.fieldChangedBy(node) != null) {
      nodes.add(node);
      return;
    }
    final known = members;
    final callee = known?.calleeOf(node);
    if (known == null || callee == null) return;
    final body = known.bodies[callee];
    if (body != null && DisposedGuard.startsWithCheck(body)) return;
    if (known.notifies(callee) || _writes(known: known, callee: callee)) {
      nodes.add(node);
    }
  }

  /// Whether [callee] writes the state, itself or through a member.
  bool _writes({required ProviderMembers known, required Element callee}) {
    final isCached = _writing[callee];
    if (isCached != null) return isCached;
    _writing[callee] = false;
    final inner = _Writes(changes: changes, members: known).._writing.addAll(_writing);
    known.bodies[callee]?.accept(inner);
    return _writing[callee] = inner.nodes.isNotEmpty;
  }
}
