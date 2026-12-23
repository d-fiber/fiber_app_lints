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
import 'package:fiber_app_lints/src/analysis/naming/text_name.dart';

/// A warning on an `AnalytikaId` whose name is not in snake_case, like
/// every name Fiber writes as text: `AnalytikaId('save_task')`.
///
/// Bad:
///
/// ```dart
/// AnalytikaId('saveTask')
/// ```
///
/// Good:
///
/// ```dart
/// AnalytikaId('save_task')
/// ```
///
/// There is no quick fix: the analytics keep the taps and the errors of a
/// part of the interface under its id, so a new id starts a new series, and
/// the rows recorded before stay under the old one. Choose the id before a
/// version ships.
final class AnalytikaIdNameFormat extends AnalysisRule {
  /// The diagnostic: `{0}` is the id, `{1}` what is wrong with it, `{2}`
  /// the id in snake_case.
  static const LintCode code = LintCode(
    'analytika_id_name_format',
    "The analytics id '{0}' {1}: an id is named in lowercase letters, digits and underscores.",
    correctionMessage:
        "Name it in snake_case, such as '{2}'. The analytics already recorded stay under '{0}', and a new series "
        'starts under the new id.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  AnalytikaIdNameFormat()
    : super(name: 'analytika_id_name_format', description: 'The name of an AnalytikaId is in snake_case.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) =>
      registry.addInstanceCreationExpression(this, _Visitor(this));
}

/// Reports the ids that break [AnalytikaIdNameFormat].
final class _Visitor extends SimpleAstVisitor<void> {
  final AnalytikaIdNameFormat rule;

  _Visitor(this.rule);

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final type = node.constructorName.type.element;
    final uri = type?.library?.uri;
    if (type?.name != 'AnalytikaId' || uri == null || !uri.isScheme('package')) return;
    if (uri.pathSegments.first != 'fiber_analytika') return;
    final arguments = node.argumentList.arguments;
    final value = arguments.length == 1 ? arguments.single : null;
    if (value is! SimpleStringLiteral) return;
    final name = TextName(value.value);
    final fault = name.isSnakeCase ? null : 'is not in snake_case starting with a letter';
    if (fault == null) return;
    rule.reportAtNode(value, arguments: <Object>[name.text, fault, name.suggestion('save_task')]);
  }
}
