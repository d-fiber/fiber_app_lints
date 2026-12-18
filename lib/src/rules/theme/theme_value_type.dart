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
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_values.dart';

/// An error on a value the app adds to the theme whose type is not the
/// type of its part.
///
/// Each part holds one kind of value, so a screen knows what it reads
/// from the name of the part alone, and the generated `Text` and `Gap`
/// can be built from every value of the fonts and of the spaces:
///
/// ```text
/// Colors         a group of colors of colors.dart, such as FeedbackColors
/// a group        Color
/// Fonts          TextStyle
/// Spacing        double
/// Radii          double
/// Borders        double
/// Shadows        List<BoxShadow>
/// Opacities      double
/// Sizes          double, or a group of sizes of sizes.dart, such as ControlSizes
/// a group        double
/// Durations      Duration
/// Easings        Curve
/// Interaction    double or Color
/// Layout         EdgeInsets
/// Transitions    ThemeChangeAnimation
/// ```
///
/// ```dart
/// int get small => 4;               // double get small => 4;
/// Color get cardRadius => ...;      // in radii.dart: double get card => 12;
/// double get page => 16;            // in layout.dart: EdgeInsets get page => const EdgeInsets.all(16);
/// BoxShadow get card => ...;        // in shadows.dart: List<BoxShadow> get card => <BoxShadow>[...];
/// Cubic get standard => ...;        // in easings.dart: Curve get standard => const Cubic(0.2, 0, 0, 1);
/// ```
///
/// A size that belongs to no group, such as the width the content of a
/// page is held to, is a `double` of `Sizes` itself, next to the groups:
///
/// ```dart
/// double get content => 720;
/// ```
///
/// A nullable type, such as `double?`, is reported too: the generated
/// widgets read every value, and a screen never checks for `null`. A value
/// Fiber reads, one that overrides a getter of the class it extends,
/// has the type Fiber gives it, which the compiler checks; an `@override`
/// on a getter Fiber does not declare does not exempt it. A value whose
/// type does not resolve, while the file is being written, is left to the
/// compiler.
final class ThemeValueType extends AnalysisRule {
  /// The diagnostic: `{0}` is the value, `{1}` its type, `{2}` the class,
  /// `{3}` the type the class holds.
  static const LintCode code = LintCode(
    'theme_value_type',
    "The value '{0}' has the type {1}, but the values of {2} are {3}.",
    correctionMessage: 'Give the value the type of its part, or move it to the part that holds that type.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The rule, as the plugin registers it.
  ThemeValueType()
    : super(name: 'theme_value_type', description: 'Each value the app adds to the theme has the type of its part.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(
      this,
      ThemeUnitVisitor(
        context: context,
        visitorFor: (part) => part == ThemePart.theme ? null : _Visitor(rule: this, part: part),
      ),
    );
  }
}

/// Reports the values that break [ThemeValueType].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeValueType rule;
  final ThemePart part;

  _Visitor({required this.rule, required this.part});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final classes = node.declarations.whereType<ClassDeclaration>().toList();
    final groups = <String>[
      for (final declaration in classes)
        if (ThemePart.extendedBy(declaration) == null) declaration.namePart.typeName.lexeme,
    ];
    for (final declaration in classes) {
      final extended = ThemePart.extendedBy(declaration);
      final name = declaration.namePart.typeName.lexeme;
      final isGroup = extended == null && part.isGrouped && name != part.className;
      if (extended != part && !isGroup) continue;
      for (final getter in ThemeValues.addedOf(declaration)) {
        final type = getter.declaredFragment?.element.returnType;
        if (type == null || type is InvalidType) continue;
        final expected = type.nullabilitySuffix == NullabilitySuffix.none
            ? _expected(type: type, isGroup: isGroup, groups: groups)
            : _expected(type: null, isGroup: isGroup, groups: groups);
        if (expected == null) continue;
        rule.reportAtToken(
          getter.name,
          arguments: <Object>[getter.name.lexeme, type.getDisplayString(), name, expected],
        );
      }
    }
  }

  /// The types the values hold, as the message says them, when [type]
  /// is not one of them, or `null` when it is.
  String? _expected({required DartType? type, required bool isGroup, required List<String> groups}) {
    bool isFlutter(String name) => ThemeValues.isFlutterType(type: type, name: name);
    final isDouble = type != null && type.isDartCoreDouble;
    if (isGroup && part == ThemePart.sizes) return isDouble ? null : 'double';
    if (isGroup) return isFlutter('Color') ? null : 'Color';
    return switch (part) {
      ThemePart.colors =>
        type is InterfaceType && groups.contains(type.element.name) ? null : 'the groups of colors of colors.dart',
      ThemePart.sizes =>
        isDouble || (type is InterfaceType && groups.contains(type.element.name))
            ? null
            : 'double or the groups of sizes of sizes.dart',
      ThemePart.fonts => isFlutter('TextStyle') ? null : 'TextStyle',
      ThemePart.spacing || ThemePart.radii || ThemePart.borders || ThemePart.opacities => isDouble ? null : 'double',
      ThemePart.shadows => _isBoxShadows(type) ? null : 'List<BoxShadow>',
      ThemePart.easings => isFlutter('Curve') ? null : 'Curve',
      ThemePart.durations => ThemeValues.isCoreType(type: type, name: 'Duration') ? null : 'Duration',
      ThemePart.interaction => isDouble || isFlutter('Color') ? null : 'double or Color',
      ThemePart.layout => isFlutter('EdgeInsets') ? null : 'EdgeInsets',
      ThemePart.transitions =>
        ThemeValues.isFiberType(type: type, name: 'ThemeChangeAnimation') ? null : 'ThemeChangeAnimation',
      ThemePart.springs => ThemeValues.isFiberType(type: type, name: 'SpringMotion') ? null : 'SpringMotion',
      ThemePart.surfaces => ThemeValues.isFiberType(type: type, name: 'SurfaceStyle') ? null : 'SurfaceStyle',
      ThemePart.buttons =>
        ThemeValues.isFiberType(type: type, name: 'ButtonStyle') ||
                ThemeValues.isFiberType(type: type, name: 'IconButtonStyle')
            ? null
            : 'ButtonStyle or IconButtonStyle',
      ThemePart.switches => ThemeValues.isFiberType(type: type, name: 'SwitchStyle') ? null : 'SwitchStyle',
      ThemePart.checkboxes => ThemeValues.isFiberType(type: type, name: 'CheckboxStyle') ? null : 'CheckboxStyle',
      ThemePart.radios => ThemeValues.isFiberType(type: type, name: 'RadioStyle') ? null : 'RadioStyle',
      ThemePart.segmentedControls =>
        ThemeValues.isFiberType(type: type, name: 'SegmentedControlStyle') ? null : 'SegmentedControlStyle',
      ThemePart.theme => null,
    };
  }

  /// Whether [type] is a `List` of the `BoxShadow` of Flutter, as a
  /// `BoxDecoration` takes it.
  static bool _isBoxShadows(DartType? type) =>
      type is InterfaceType &&
      type.isDartCoreList &&
      type.typeArguments.length == 1 &&
      ThemeValues.isFlutterType(type: type.typeArguments.single, name: 'BoxShadow') &&
      type.typeArguments.single.nullabilitySuffix == NullabilitySuffix.none;
}
