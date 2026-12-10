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
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_values.dart';

/// An error on a color of the theme written without its light and its
/// dark value: a raw `Color`, or a color of Flutter such as `Colors.red`.
///
/// The app shows the light or the dark mode, and every color of the theme
/// says what it is in each, so a screen never checks the mode itself:
///
/// ```dart
/// Color get error => const Color(0xFFE34F45);
/// Color get error => const ThemeColor(light: Color(0xFFE34F45), dark: Color(0xFFFF6961)).color;
/// ```
///
/// A color derived from another color of the theme follows its mode, and
/// is not reported: `primary.withAlpha(125)`, or `brandAt(0.16)` in
/// `Interaction`. `ThemeColor.both(...)` says on purpose that a color is
/// the same in both modes.
final class ThemeColorLightDark extends AnalysisRule {
  /// The diagnostic: `{0}` is the color as written.
  static const LintCode code = LintCode(
    'theme_color_light_dark',
    "The color '{0}' of the theme has no light and dark value.",
    correctionMessage:
        'Write it as ThemeColor(light: Color(...), dark: Color(...)).color, or derive it from another color '
        'of the theme.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The classes of colors of Flutter, whose colors have one value.
  static const List<String> flutterColors = <String>['Colors', 'CupertinoColors'];

  /// The rule, as the plugin registers it.
  ThemeColorLightDark()
    : super(
        name: 'theme_color_light_dark',
        description: 'Each color of the theme has a light and a dark value, or derives from another one.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(this, ThemeUnitVisitor(context: context, visitorFor: (part) => _Visitor(this)));
  }

  /// Whether [node] reads a color of [flutterColors], such as
  /// `Colors.red`.
  static bool isFlutterColor(Expression node) {
    final target = switch (node) {
      PrefixedIdentifier(:final prefix) => prefix.element,
      PropertyAccess(:final realTarget) when realTarget is Identifier => realTarget.element,
      _ => null,
    };
    return target is InterfaceElement && flutterColors.contains(target.name) && FlutterElement.isFlutter(target);
  }

  /// Whether [node] creates a `Color`.
  static bool isColor(InstanceCreationExpression node) =>
      ThemeValues.isFlutterClass(element: node.constructorName.type.element, name: 'Color');
}

/// Reports the colors that break [ThemeColorLightDark].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeColorLightDark rule;

  _Visitor(this.rule);

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!ThemeColorLightDark.isColor(node) || _inThemeColor(node)) return;
    rule.reportAtNode(node, arguments: <Object>[node.toSource()]);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) => _checkFlutterColor(node);

  @override
  void visitPropertyAccess(PropertyAccess node) => _checkFlutterColor(node);

  void _checkFlutterColor(Expression node) {
    if (!ThemeColorLightDark.isFlutterColor(node)) return;
    rule.reportAtNode(node, arguments: <Object>[node.toSource()]);
  }

  /// Whether [node] is an argument of a `ThemeColor`, as its light or its
  /// dark value.
  static bool _inThemeColor(InstanceCreationExpression node) {
    var parent = node.parent;
    if (parent is NamedArgument) parent = parent.parent;
    final creation = parent is ArgumentList ? parent.parent : null;
    return creation is InstanceCreationExpression && creation.constructorName.type.name.lexeme == 'ThemeColor';
  }
}
