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
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/provider/state_change.dart';
import 'package:path/path.dart' as p;

/// A warning on a `catch` of a provider that neither logs the error with
/// `log`, through one of its groups of messages, nor writes it in the
/// state, nor throws again.
///
/// A silent `catch` hides the failure from the user and from the logs: the
/// screen looks fine while nothing happened. Logged, the failure is found
/// again; in the state, the screen tells the user. A method of the file
/// the `catch` calls, such as `_fail(error)`, counts for what it does.
///
/// Bad, then good:
///
/// ```dart
/// try {
///   await _tasks.add(title: title, cost: cost);
/// } on TaskException {
///   return;
/// }
///
/// try {
///   await _tasks.add(title: title, cost: cost);
/// } on TaskException catch (error) {
///   log.tasks.notAdded(error: error);
///   state._error = AddTaskError.notSaved;
///   notifyListeners();
/// }
/// ```
final class NoSilentCatch extends AnalysisRule {
  /// The diagnostic.
  static const LintCode code = LintCode(
    'no_silent_catch',
    'This catch hides the error.',
    correctionMessage:
        'Log it with log, write it in the state for the screen, or both; '
        'or throw it again.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  NoSilentCatch()
    : super(
        name: 'no_silent_catch',
        description:
            'A catch of a provider logs the error, writes it in the state, '
            'or throws it again.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCatchClause(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the catches that break [NoSilentCatch].
final class _Visitor extends SimpleAstVisitor<void> {
  final NoSilentCatch rule;
  final RuleContext context;
  CompilationUnit? _unit;
  Map<Element, FunctionBody> _bodies = <Element, FunctionBody>{};
  StateChange _changes = const StateChange(<InterfaceElement>{});

  _Visitor({required this.rule, required this.context});

  @override
  void visitCatchClause(CatchClause node) {
    final path = context.currentUnit?.file.path ?? '';
    if (!p.basename(path).endsWith(ProviderFile.suffix) &&
        !p
            .basename(context.definingUnit.file.path)
            .endsWith(ProviderFile.suffix)) {
      return;
    }
    final unit = node.thisOrAncestorOfType<CompilationUnit>();
    if (unit != null && !identical(unit, _unit)) {
      _unit = unit;
      _bodies = _bodiesOf(unit);
      _changes = StateChange(<InterfaceElement>{
        for (final provider in ProviderFile.providersOf(unit))
          ...StateChange.of(provider).states,
      });
    }
    final handled = _Handled(bodies: _bodies, changes: _changes);
    node.body.accept(handled);
    if (handled.isHandled) return;
    rule.reportAtToken(node.onKeyword ?? node.catchKeyword ?? node.beginToken);
  }

  /// The bodies of the methods and functions of [unit], by their element,
  /// so that a `catch` that calls a helper reads the helper too.
  static Map<Element, FunctionBody> _bodiesOf(CompilationUnit unit) {
    final bodies = <Element, FunctionBody>{};
    for (final declaration in unit.declarations) {
      if (declaration is FunctionDeclaration) {
        final element = declaration.declaredFragment?.element;
        if (element != null) {
          bodies[element] = declaration.functionExpression.body;
        }
        continue;
      }
      final members = switch (declaration) {
        ClassDeclaration() => declaration.body.members,
        MixinDeclaration() => declaration.body.members,
        ExtensionDeclaration() => declaration.body.members,
        ExtensionTypeDeclaration() => declaration.body.members,
        EnumDeclaration() => declaration.body.members,
        _ => const <ClassMember>[],
      };
      for (final member in members) {
        if (member is! MethodDeclaration) continue;
        final element = member.declaredFragment?.element;
        if (element != null) {
          bodies[element] = member.body;
        }
      }
    }
    return bodies;
  }
}

/// Whether a body logs, writes the state, or throws, itself or through a
/// helper of its file.
final class _Handled extends RecursiveAstVisitor<void> {
  /// The methods and functions of the file, by their element.
  final Map<Element, FunctionBody> bodies;

  /// What changes the states of the providers of the file.
  final StateChange changes;
  bool isHandled = false;
  final Set<Element> _visited = <Element>{};

  _Handled({required this.bodies, required this.changes});

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.realTarget;
    if (target != null && _isLog(target)) {
      isHandled = true;
    }
    if (changes.fieldChangedBy(node) != null) {
      isHandled = true;
    }
    final element = node.methodName.element?.baseElement;
    final body = element == null ? null : bodies[element];
    if (body != null && _visited.add(element!)) {
      body.accept(this);
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    if (changes.fieldChangedBy(node) != null) {
      isHandled = true;
    }
    super.visitAssignmentExpression(node);
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    if (changes.fieldChangedBy(node) != null) {
      isHandled = true;
    }
    super.visitPostfixExpression(node);
  }

  @override
  void visitPrefixExpression(PrefixExpression node) {
    if (changes.fieldChangedBy(node) != null) {
      isHandled = true;
    }
    super.visitPrefixExpression(node);
  }

  @override
  void visitRethrowExpression(RethrowExpression node) => isHandled = true;

  @override
  void visitThrowExpression(ThrowExpression node) => isHandled = true;

  /// Whether [target] is `log`, or a group of it such as `log.tasks`.
  static bool _isLog(Expression target) => switch (target) {
    SimpleIdentifier(:final name) => name == 'log',
    PrefixedIdentifier(:final prefix, :final identifier) =>
      identifier.name == 'log' || prefix.name == 'log',
    PropertyAccess(:final target?, :final propertyName) =>
      propertyName.name == 'log' || _isLog(target),
    PropertyAccess(:final propertyName) => propertyName.name == 'log',
    _ => false,
  };
}
