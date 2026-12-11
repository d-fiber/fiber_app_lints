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
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_values.dart';

/// An error on a style of text of the theme that is not the `style` of a
/// `ThemeFont`: a `TextStyle(...)` written by hand, a style of another
/// library, or a family of fonts given as a `String`.
///
/// A style of the theme is the `style` of a constant `ThemeFont`, which
/// picks the `Font` of the system the app runs on, among those of the
/// family of the app, and writes it in the family of the fonts, the fonts
/// of the assets included. A `TextStyle` written by hand misses all of it,
/// and a family written as a `String` is a font the app may not hold:
///
/// ```dart
/// TextStyle get title1 => const TextStyle(fontSize: 28, fontFamily: 'Inter');
/// TextStyle get title1 => GoogleFonts.inter(fontSize: 28);
/// TextStyle get title1 =>
///     const ThemeFont.all(Font(size: 28, weight: FontWeight.w700, height: 33 / 28, letterSpacing: 0)).style;
/// ```
///
/// Every constructor of `ThemeFont` is fine, `ThemeFont.all` as well as
/// the one that takes a `Font` per system. A style derived from another
/// style of the fonts is not reported, such as
/// `body1.copyWith(decoration: TextDecoration.underline)`, since it keeps
/// what its `ThemeFont` gave; only a `fontFamily` written as a `String` in
/// it is. The family is `FontFamily.inter`, `FontFamily.system` or a font
/// of the assets, `Assets.fonts.brand`: a `fontFamily`, `family`,
/// `fontFamilyFallback` or `package` given any `String`, a constant or a
/// variable as well as a literal, is reported. A `TextStyle` given to
/// `merge` or `apply` of a style of the fonts, such as
/// `body1.merge(const TextStyle(decoration: TextDecoration.underline))`,
/// is derived, as with `copyWith`.
final class ThemeFontStyle extends AnalysisRule {
  /// The diagnostic: `{0}` is what is written instead.
  static const LintCode code = LintCode(
    'theme_font_style',
    'The style of text of the theme is not the style of a ThemeFont: {0}.',
    correctionMessage:
        'Write it as const ThemeFont.all(Font(...)).style, or as a ThemeFont with a Font for each system of the '
        'family, with the family of the fonts as FontFamily.<name>, FontFamily.system or Assets.fonts.<name>.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The rule, as the plugin registers it.
  ThemeFontStyle()
    : super(name: 'theme_font_style', description: 'Each style of text of the theme is the style of a ThemeFont.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(this, ThemeUnitVisitor(context: context, visitorFor: (part) => _Visitor(this)));
  }
}

/// Reports the styles that break [ThemeFontStyle].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeFontStyle rule;

  _Visitor(this.rule);

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) => _checkCreation(node);

  @override
  void visitDotShorthandConstructorInvocation(DotShorthandConstructorInvocation node) => _checkCreation(node);

  void _checkCreation(Expression node) {
    if (!_createsTextStyle(node) || _isMerged(node)) return;
    rule.reportAtNode(node, arguments: <Object>['a TextStyle']);
  }

  @override
  void visitNamedArgument(NamedArgument node) {
    final creation = node.parent?.parent;
    if (!_familyArguments.contains(node.name.lexeme) ||
        !_isText(node.argumentExpression) ||
        (creation is Expression && _createsTextStyle(creation) && !_isMerged(creation))) {
      return;
    }
    rule.reportAtNode(node, arguments: <Object>['a family of fonts written as a String']);
  }

  /// The arguments of a style that name a family of fonts.
  static const List<String> _familyArguments = <String>['fontFamily', 'family', 'fontFamilyFallback', 'package'];

  /// Whether [value] is a `String`, or a list of them, whatever its form.
  static bool _isText(Expression value) {
    if (value is StringLiteral) return true;
    final type = value.staticType;
    if (type is! InterfaceType) return false;
    if (type.isDartCoreString) return true;
    return type.isDartCoreList && type.typeArguments.length == 1 && type.typeArguments.single.isDartCoreString;
  }

  /// Whether [node] is the argument of a `merge` or an `apply`, which
  /// derives a style from the one it is called on.
  static bool _isMerged(Expression node) {
    final list = node.parent;
    final call = list is ArgumentList ? list.parent : null;
    return call is MethodInvocation &&
        (call.methodName.name == 'merge' || call.methodName.name == 'apply') &&
        call.realTarget != null;
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final value = ThemeValues.valueOf(node);
    final declaration = node.parent?.parent;
    if (!node.isGetter ||
        node.isStatic ||
        value == null ||
        declaration is! ClassDeclaration ||
        !ThemeValues.isFlutterType(type: node.declaredFragment?.element.returnType, name: 'TextStyle')) {
      return;
    }
    final styles = <String>[for (final getter in ThemeValues.gettersOf(declaration)) getter.name.lexeme];
    if (_isDerived(value: value, styles: styles)) return;
    if (_createsTextStyle(value)) return;
    rule.reportAtNode(value, arguments: <Object>['a style that no ThemeFont gives']);
  }

  /// Whether [node] creates a `TextStyle`, with its class named or as a
  /// shorthand such as `.new(fontSize: 12)`, which is reported whole.
  static bool _createsTextStyle(Expression node) =>
      (node is InstanceCreationExpression || node is DotShorthandConstructorInvocation) &&
      ThemeValues.isFlutterType(type: node.staticType, name: 'TextStyle');

  /// Whether [value] is the `style` of a `ThemeFont` of `fiber_app`, with
  /// any of its constructors.
  static bool _isThemeFontStyle(Expression value) {
    if (value is! PropertyAccess || value.propertyName.name != 'style') return false;
    final target = value.realTarget.unParenthesized;
    if (target is! InstanceCreationExpression) return false;
    final element = target.constructorName.type.element;
    return element is InterfaceElement &&
        element.name == 'ThemeFont' &&
        element.library.uri.toString().startsWith('package:fiber_app/');
  }

  /// Whether [value] is the `style` of a `ThemeFont`, or starts from it or
  /// from another style of the class, one of [styles], such as
  /// `body1.copyWith(fontSize: 28)`.
  static bool _isDerived({required Expression value, required List<String> styles}) {
    var expression = value.unParenthesized;
    while (true) {
      if (_isThemeFontStyle(expression)) return true;
      switch (expression) {
        case SimpleIdentifier(:final name):
          return styles.contains(name);
        case MethodInvocation(:final realTarget?):
          expression = realTarget.unParenthesized;
        case PropertyAccess(:final realTarget):
          expression = realTarget.unParenthesized;
        case PrefixedIdentifier(:final prefix):
          expression = prefix;
        case CascadeExpression(:final target):
          expression = target.unParenthesized;
        default:
          return false;
      }
    }
  }
}
