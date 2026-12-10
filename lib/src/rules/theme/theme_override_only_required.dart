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
import 'package:fiber_app_lints/src/analysis/theme/fiber_overrides.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';

/// A note on an `@override` in the theme of an app on a value Fiber gives
/// a default for.
///
/// In a file of the theme, `@override` marks the values Fiber requires,
/// those it declares abstract, such as the `family` of the fonts: the app
/// cannot leave them out. A value Fiber gives a default for, such as the
/// `pressed` color of the interaction, is written as a plain getter, as the
/// values the app adds are, so that the `@override` of a file lists what
/// the app must write and nothing else. A quick fix removes it.
///
/// ```dart
/// @override
/// ThemeFontFamily get family => FontFamily.inter; // required by Fiber
///
/// Color get pressed => brandAt(0.16); // not `@override Color get pressed`
/// ```
final class ThemeOverrideOnlyRequired extends AnalysisRule {
  /// The diagnostic: `{0}` is the value.
  static const LintCode code = LintCode(
    'theme_override_only_required',
    "The value '{0}' has a default in Fiber, so it is written without '@override'.",
    correctionMessage: "Remove the '@override': in the theme it marks only the values Fiber requires.",
    severity: DiagnosticSeverity.INFO,
  );

  /// The rule, as the plugin registers it.
  ThemeOverrideOnlyRequired()
    : super(
        name: 'theme_override_only_required',
        description: "In the theme, only the values Fiber requires are written with '@override'.",
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(this, ThemeUnitVisitor(context: context, visitorFor: (part) => _Visitor(this)));
  }
}

/// Reports the `@override` that break [ThemeOverrideOnlyRequired].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeOverrideOnlyRequired rule;

  _Visitor(this.rule);

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final annotation = node.metadata.where((annotation) => annotation.name.name == 'override').firstOrNull;
    if (annotation == null) return;
    final overridden = FiberOverrides.overriddenBy(node);
    if (overridden.isEmpty || !overridden.every(FiberOverrides.isOptional)) return;
    rule.reportAtNode(annotation, arguments: <Object>[node.name.lexeme]);
  }
}
