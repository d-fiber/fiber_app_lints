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

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/provider/notify_flow.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_members.dart';
import 'package:fiber_app_lints/src/analysis/provider/state_change.dart';
import 'package:path/path.dart' as p;

/// A warning on a `notifyListeners()` of a provider with nothing written
/// in the state before it.
///
/// Each notify rebuilds the view. With the state as it was, the screen is
/// built again for nothing, and the call hides where the state really
/// changes. Before it, the member writes a field of the state, changes one
/// in place, calls a method of the app or of Flutter on the state, such as
/// `state.title.clear()`, or calls a member of the file that does. A read
/// such as `state.items.contains(id)` changes nothing. A private helper
/// that only notifies, such as `_refresh()`, counts for where it is
/// called. A closure that only notifies, such as
/// `onChanged: (_) => notifyListeners()`, forwards a change made
/// elsewhere, and a notify after an `await` or inside an `await for` may
/// follow a change read
/// through a service: neither is reported. A notify right after another
/// one is left to `duplicate_notify`.
///
/// Bad, then good:
///
/// ```dart
/// void refresh() {
///   log.tasks.refreshed();
///   notifyListeners();
/// }
///
/// void refresh() {
///   state.tasks = _tasks.tasks.value;
///   notifyListeners();
/// }
/// ```
final class UselessNotify extends AnalysisRule {
  /// The diagnostic.
  static const LintCode code = LintCode(
    'useless_notify',
    'notifyListeners() runs with nothing written in the state.',
    correctionMessage:
        'Write the state before it, or remove it: the screen rebuilds for '
        'nothing.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UselessNotify()
    : super(
        name: 'useless_notify',
        description:
            'A provider calls notifyListeners() only after writing its '
            'state.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Checks the providers of a file for [UselessNotify].
final class _Visitor extends SimpleAstVisitor<void> {
  final UselessNotify rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final path = context.currentUnit?.file.path ?? '';
    if (!p.basename(path).endsWith(ProviderFile.suffix)) return;
    for (final provider in ProviderFile.providersOf(node)) {
      final members = ProviderMembers(provider: provider, unit: node);
      final repeated = NotifyFlow.of(members).repeated;
      final notifies = _Notifies();
      provider.declaration.accept(notifies);
      for (final notify in notifies.found) {
        if (repeated.contains(notify) ||
            _forwards(notify) ||
            _followsChange(members: members, notify: notify, visited: <Element>{})) {
          continue;
        }
        rule.reportAtNode(notify);
      }
    }
  }

  /// Whether [notify] is the whole body of a closure.
  static bool _forwards(MethodInvocation notify) {
    final parent = notify.parent;
    if (parent is ExpressionFunctionBody) {
      return parent.parent is FunctionExpression;
    }
    final block = parent is ExpressionStatement ? parent.parent : null;
    return block is Block &&
        block.statements.length == 1 &&
        block.parent is BlockFunctionBody &&
        block.parent?.parent is FunctionExpression;
  }

  /// Whether the member around [notify] changes the state, or awaits,
  /// before it, or is a private helper called after such a change.
  static bool _followsChange({
    required ProviderMembers members,
    required AstNode notify,
    required Set<Element> visited,
  }) {
    final member = notify.thisOrAncestorOfType<ClassMember>();
    if (member == null) return true;
    final changes = _Changes(members: members, before: notify.offset);
    member.accept(changes);
    if (changes.isFound) return true;
    final element = member is MethodDeclaration ? member.declaredFragment?.element.baseElement : null;
    if (member is! MethodDeclaration ||
        element == null ||
        !member.name.lexeme.startsWith('_') ||
        !visited.add(element)) {
      return false;
    }
    final calls = _Calls(members: members, callee: element);
    members.provider.declaration.accept(calls);
    return calls.found.any((call) => _followsChange(members: members, notify: call, visited: visited));
  }
}

/// The calls of a provider to one of its members.
final class _Calls extends RecursiveAstVisitor<void> {
  final ProviderMembers members;
  final Element callee;
  final List<AstNode> found = <AstNode>[];

  _Calls({required this.members, required this.callee});

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (members.calleeOf(node) == callee) {
      found.add(node);
    }
    super.visitMethodInvocation(node);
  }
}

/// The calls to `notifyListeners()` of a provider.
final class _Notifies extends RecursiveAstVisitor<void> {
  final List<MethodInvocation> found = <MethodInvocation>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (ProviderMembers.isNotify(node)) {
      found.add(node);
    }
    super.visitMethodInvocation(node);
  }
}

/// Whether a code changes the state, or awaits, before an offset: itself,
/// in its closures, or through a member of the file it calls.
final class _Changes extends RecursiveAstVisitor<void> {
  final ProviderMembers members;

  /// Where the code stops being read, or `null` to read all of it.
  final int? before;

  /// The members already read, so that a recursion ends.
  final Set<Element> visited;
  bool isFound = false;

  _Changes({required this.members, required this.before, Set<Element>? visited}) : visited = visited ?? <Element>{};

  @override
  void visitAwaitExpression(AwaitExpression node) {
    if (_isBefore(node) && before != null) {
      isFound = true;
    }
    super.visitAwaitExpression(node);
  }

  @override
  void visitForStatement(ForStatement node) {
    if (node.awaitKeyword != null && before != null && node.offset < before!) {
      isFound = true;
    }
    super.visitForStatement(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.realTarget;
    if (_isBefore(node) && target != null && !_onlyReads(node) && members.changes.readsState(target)) {
      isFound = true;
    }
    _check(node);
    super.visitMethodInvocation(node);
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    _check(node);
    super.visitAssignmentExpression(node);
  }

  @override
  void visitPrefixExpression(PrefixExpression node) {
    _check(node);
    super.visitPrefixExpression(node);
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    _check(node);
    super.visitPostfixExpression(node);
  }

  @override
  void visitArgumentList(ArgumentList node) {
    for (final argument in node.arguments) {
      final value = argument.argumentExpression;
      if (_isBefore(argument) && _isState(value)) {
        isFound = true;
      }
    }
    super.visitArgumentList(node);
  }

  void _check(AstNode node) {
    if (!_isBefore(node)) return;
    if (members.changes.fieldChangedBy(node) != null) {
      isFound = true;
      return;
    }
    final callee = members.calleeOf(node);
    if (callee == null || !visited.add(callee)) return;
    final inner = _Changes(members: members, before: null, visited: visited);
    members.bodies[callee]?.accept(inner);
    if (inner.isFound) {
      isFound = true;
    }
  }

  bool _isBefore(AstNode node) => before == null || node.end <= before!;

  static bool _isState(Expression expression) => StateChange.isState(expression);

  /// Whether [node] is a method of `dart:` that only reads, such as
  /// `contains` or `where`, on a list, a map or a string.
  static bool _onlyReads(MethodInvocation node) {
    final library = node.methodName.element?.library?.uri.toString() ?? '';
    return library.startsWith('dart:') && !StateChange.mutations.contains(node.methodName.name);
  }
}
