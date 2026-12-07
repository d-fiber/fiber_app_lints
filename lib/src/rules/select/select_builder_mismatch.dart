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
import 'package:fiber_app_lints/src/analysis/consumers/scope_consumer.dart';
import 'package:fiber_app_lints/src/analysis/select/select_mismatch.dart';

/// A warning on a builder (or painter) that reads a value its `select` does
/// not return.
///
/// When that value changes alone, the widget does not rebuild and the screen
/// shows an old value.
///
/// Bad:
///
/// ```dart
/// ProviderBuilder<ProviderChat>(
///   select: (p) => p.state.isSending,
///   builder: (p) => Text(p.filter),
/// );
/// ```
///
/// Good, as the quick fix writes it:
///
/// ```dart
/// ProviderBuilder<ProviderChat>(
///   select: (p) => [p.state.isSending, p.filter],
///   builder: (p) => Text(p.filter),
/// );
/// ```
final class SelectBuilderMismatch extends AnalysisRule {
  /// The diagnostic: `{0}` is the read, `{1}` the select parameter, `{2}`
  /// the complete select body, `{3}` `builder` or `painter`, `{4}` the
  /// widget, `{5}` `rebuild` or `repaint`.
  static const LintCode code = LintCode(
    'select_builder_mismatch',
    "'{0}' is read by {3} but not covered by select: the {4} will not "
        '{5} when it changes.',
    correctionMessage: "Use 'select: ({1}) => {2}'.",
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  SelectBuilderMismatch()
    : super(
        name: 'select_builder_mismatch',
        description:
            'ProviderBuilder.builder / ProviderPaint.painter reads values '
            'that select does not cover.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

/// Reports the nodes that break [SelectBuilderMismatch].
final class _Visitor extends SimpleAstVisitor<void> {
  final SelectBuilderMismatch rule;

  _Visitor(this.rule);

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final consumer = ScopeConsumer.of(node);
    if (consumer == null) return;
    final mismatch = selectMismatch(consumer);
    if (mismatch == null) return;
    for (final read in mismatch.missing) {
      rule.reportAtNode(
        read,
        arguments: [
          read.toSource(),
          mismatch.parameterName,
          mismatch.expression,
          consumer.kind.callbackName,
          consumer.kind.widget.className,
          consumer.kind.update,
        ],
      );
    }
  }
}
