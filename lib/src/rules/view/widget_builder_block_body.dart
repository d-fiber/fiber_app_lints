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
import 'package:fiber_app_lints/src/analysis/view/widget_arrow_body.dart';

/// A warning on a function that returns a widget with `=>`: what builds a
/// widget is written in a block with `return`.
///
/// A tree of widgets then reads the same everywhere, `build` and every
/// `builder`, and a line can be added before the `return` without
/// rewriting the function. The `=>` stays for what only calls or reads,
/// such as `onPressed: () => provider.save()` or
/// `select: (provider) => provider.state.count`.
///
/// Bad, then good:
///
/// ```dart
/// @override
/// Widget build(BuildContext context) => Provider(
///   create: (_) => SettingsProvider(),
///   builder: (context, provider, child) => Scaffold(...),
/// );
///
/// @override
/// Widget build(BuildContext context) {
///   return Provider(
///     create: (_) => SettingsProvider(),
///     builder: (context, provider, child) {
///       return Scaffold(...);
///     },
///   );
/// }
/// ```
final class WidgetBuilderBlockBody extends AnalysisRule {
  /// The diagnostic.
  static const LintCode code = LintCode(
    'widget_builder_block_body',
    'This function returns a widget with =>.',
    correctionMessage: 'Write it as a block: { return ...; }.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  WidgetBuilderBlockBody()
    : super(
        name: 'widget_builder_block_body',
        description:
            'A function that returns a widget is written in a block with '
            'return.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final visitor = _Visitor(rule: this, context: context);
    registry
      ..addFunctionExpression(this, visitor)
      ..addMethodDeclaration(this, visitor);
  }
}

/// Reports the bodies that break [WidgetBuilderBlockBody].
final class _Visitor extends SimpleAstVisitor<void> {
  final WidgetBuilderBlockBody rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitFunctionExpression(FunctionExpression node) => _check(node.body);

  @override
  void visitMethodDeclaration(MethodDeclaration node) => _check(node.body);

  void _check(FunctionBody body) {
    final path = context.currentUnit?.file.path ?? '';
    final arrow = WidgetArrowBody.of(body);
    if (arrow == null || path.endsWith('.g.dart')) return;
    rule.reportAtToken(arrow.body.functionDefinition);
  }
}
