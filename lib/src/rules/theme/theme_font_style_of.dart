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
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_values.dart';

/// An error on a style of text of the theme written by hand: a
/// `TextStyle(...)`, or a family of fonts given as a `String`.
///
/// A style of the theme goes through `styleOf(const ThemeFont(...))`,
/// which applies the family of the fonts, the size and the weights Fiber
/// fits to each system, and the fonts of the assets. A `TextStyle` written
/// by hand misses all of it, and a family written as a `String` is a font
/// the app may not hold:
///
/// ```dart
/// TextStyle get title1 => const TextStyle(fontSize: 28, fontFamily: 'Inter');
/// TextStyle get title1 => styleOf(const ThemeFont(size: 28, weight: FontWeight.w700));
/// ```
///
/// A style derived from another style of the fonts is not reported, such
/// as `body1.copyWith(decoration: TextDecoration.underline)`, since it
/// keeps what `styleOf` gave; only a `fontFamily` written as a `String` in
/// it is. The family is `FontFamily.inter`, `FontFamily.system` or a font
/// of the assets, `Assets.fonts.brand`.
final class ThemeFontStyleOf extends AnalysisRule {
  /// The diagnostic: `{0}` is what is written by hand.
  static const LintCode code = LintCode(
    'theme_font_style_of',
    'The style of text of the theme is written by hand: {0}.',
    correctionMessage:
        'Write it as styleOf(const ThemeFont(...)), with the family of the fonts as FontFamily.<name>, '
        'FontFamily.system or Assets.fonts.<name>.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The rule, as the plugin registers it.
  ThemeFontStyleOf()
    : super(
        name: 'theme_font_style_of',
        description: 'Each style of text of the theme goes through styleOf(const ThemeFont(...)).',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(this, ThemeUnitVisitor(context: context, visitorFor: (part) => _Visitor(this)));
  }
}

/// Reports the styles that break [ThemeFontStyleOf].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeFontStyleOf rule;

  _Visitor(this.rule);

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!_isTextStyle(node)) return;
    rule.reportAtNode(node, arguments: <Object>['a TextStyle']);
  }

  @override
  void visitNamedArgument(NamedArgument node) {
    final name = node.name.lexeme;
    final creation = node.parent?.parent;
    if ((name != 'fontFamily' && name != 'family') ||
        node.argumentExpression is! StringLiteral ||
        (creation is InstanceCreationExpression && _isTextStyle(creation))) {
      return;
    }
    rule.reportAtNode(node, arguments: <Object>['a family of fonts written as a String']);
  }

  /// Whether [node] creates a `TextStyle`, which is reported whole.
  static bool _isTextStyle(InstanceCreationExpression node) =>
      ThemeValues.isFlutterClass(element: node.constructorName.type.element, name: 'TextStyle');
}
