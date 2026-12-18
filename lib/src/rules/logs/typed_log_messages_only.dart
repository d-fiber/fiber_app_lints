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
import 'package:fiber_app_lints/src/analysis/code/generated_file.dart';
import 'package:fiber_app_lints/src/analysis/logs/raw_log_call.dart';

/// A warning on a log written as a free text in `lib/`, with `Log.info`
/// and the other severities, or with a `LogWriter`: an app writes only the
/// typed messages of the `@LogMessages` group of a provider, each declared
/// once with its severity, its text and its values.
///
/// Bad:
///
/// ```dart
/// Log.info(message: 'Paying $amountCents cents.');
/// ```
///
/// Good:
///
/// ```dart
/// @LogMessages(tag: 'payment')
/// abstract final class PaymentLogs {
///   @InfoLog('Paying {amountCents} cents.')
///   void paying({required int amountCents});
/// }
///
/// log.payment.paying(amountCents: amountCents);
/// ```
///
/// Inside a provider, the quick fix declares the message in the group of
/// the file, creating the group and its `part` when there is none, turns
/// each value of the text into a named parameter, and calls it with the
/// `log` of the provider; the build of the app then writes it. Elsewhere,
/// such as in a view, the log moves to the provider by hand. The generated
/// files are not read.
final class TypedLogMessagesOnly extends AnalysisRule {
  /// The diagnostic: `{0}` is the call, such as `Log.info`.
  static const LintCode code = LintCode(
    'typed_log_messages_only',
    "'{0}' writes a free text: an app writes only the typed messages of the @LogMessages group of a provider.",
    correctionMessage:
        "Declare the message in the group of the provider, such as \"@InfoLog('Paying {amountCents} cents.') "
        "void paying({required int amountCents});\", run the build, then call 'log.<group>.paying(amountCents: ...)'.",
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  TypedLogMessagesOnly()
    : super(
        name: 'typed_log_messages_only',
        description: 'An app writes only the typed messages of the @LogMessages group of a provider.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) =>
      registry.addMethodInvocation(this, _Visitor(rule: this, context: context));
}

/// Reports the calls that break [TypedLogMessagesOnly].
final class _Visitor extends SimpleAstVisitor<void> {
  final TypedLogMessagesOnly rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final call = RawLogCall.of(node);
    if (call == null) return;
    final unit = context.currentUnit;
    final uri = unit?.unit.declaredFragment?.source.uri;
    if (uri == null || !uri.isScheme('package')) return;
    final path = 'lib/${uri.pathSegments.skip(1).join('/')}';
    if (isGeneratedPath(path)) return;
    rule.reportAtNode(node, arguments: <Object>['${node.target?.toSource() ?? ''}.${call.severity}']);
  }
}
