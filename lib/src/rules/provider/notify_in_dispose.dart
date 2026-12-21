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
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/provider/notify_flow.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_members.dart';
import 'package:path/path.dart' as p;

/// A warning on a `notifyListeners()` in the `dispose` of a provider, or
/// on a call there to a member of the file that notifies.
///
/// `dispose` runs when the screen is gone: nothing is left to build. A
/// notify before `super.dispose()` rebuilds widgets that are being
/// removed, one after it is ignored with a debug warning. Either way it
/// does nothing for the user.
///
/// Bad, then good:
///
/// ```dart
/// @override
/// void dispose() {
///   _timer?.cancel();
///   state.isRunning = false;
///   notifyListeners();
///   super.dispose();
/// }
///
/// @override
/// void dispose() {
///   _timer?.cancel();
///   super.dispose();
/// }
/// ```
final class NotifyInDispose extends AnalysisRule {
  /// The diagnostic.
  static const LintCode code = LintCode(
    'notify_in_dispose',
    'This notify runs in dispose, when no view is left to build.',
    correctionMessage: 'Remove it, or call a member that does not notify.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  NotifyInDispose() : super(name: 'notify_in_dispose', description: 'A provider does not notify in its dispose.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Checks the providers of a file for [NotifyInDispose].
final class _Visitor extends SimpleAstVisitor<void> {
  final NotifyInDispose rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final path = context.currentUnit?.file.path ?? '';
    if (!p.basename(path).endsWith(ProviderFile.suffix)) return;
    for (final provider in ProviderFile.providersOf(node)) {
      for (final member in provider.declaration.body.members) {
        if (member is MethodDeclaration && member.name.lexeme == 'dispose' && !member.isStatic) {
          final flow = NotifyFlow.of(ProviderMembers(provider: provider, unit: node));
          member.body.accept(_Notifies(rule: rule, flow: flow));
        }
      }
    }
  }
}

/// Reports the notifies of a `dispose`, the closures that run later left
/// out.
final class _Notifies extends RecursiveAstVisitor<void> {
  final NotifyInDispose rule;
  final NotifyFlow flow;

  _Notifies({required this.rule, required this.flow});

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (NotifyFlow.runsOnTheSpot(node)) {
      super.visitFunctionExpression(node);
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);
    if (ProviderMembers.isNotify(node) || flow.mayNotify(node)) {
      rule.reportAtNode(node);
    }
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    super.visitAssignmentExpression(node);
    if (flow.mayNotify(node)) {
      rule.reportAtNode(node);
    }
  }
}
