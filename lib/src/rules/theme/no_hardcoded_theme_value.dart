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
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/theme/hardcoded_theme_value.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a color, a style of text, a duration, a radius, a space, a
/// padding, a change of mode, a shadow, an easing, a width of border, an
/// opacity or the size of an icon a view or a widget writes by hand, where
/// the theme has a value.
///
/// A screen reads the look of the app from the theme, so a change of the
/// design is one line of `lib/src/common/theme/`, the dark mode follows,
/// and two screens never drift apart by a pixel:
///
/// ```dart
/// Color(0xFFE34F45)                      // Theme.colors.feedback.error
/// TextStyle(fontSize: 13)                // Text.caption1(...), or Theme.fonts.caption1
/// ThemeFont.all(Font(size: 13))          // Text.caption1(...), or Theme.fonts.caption1
/// AnimatedOpacity(duration: Duration(milliseconds: 300), ...) // duration: Theme.durations.normal
/// BorderRadius.circular(8)               // BorderRadius.circular(Theme.radii.medium)
/// BorderRadius.all(Radius.circular(8))   // BorderRadius.all(Radius.circular(Theme.radii.medium))
/// SizedBox(height: 16)                   // Gap.medium()
/// SizedBox(width: 16)                    // Gap.medium(axis: Axis.horizontal)
/// EdgeInsets.all(16)                     // Theme.layout.page, the padding of the layout that is the same
/// EdgeInsets.symmetric(horizontal: 12)   // EdgeInsets.symmetric(horizontal: Theme.spacing.small)
/// ThemeChangeAnimation.fade(duration: ...) // Theme.transitions.themeChange
/// BoxShadow(color: ..., blurRadius: 8)   // Theme.shadows.raised
/// curve: Cubic(0.2, 0, 0, 1)             // curve: Theme.easings.standard
/// curve: Curves.easeIn                   // curve: Theme.easings.enter, or the easing added for it
/// BorderSide(width: 2)                   // BorderSide(width: Theme.borders.thick)
/// Opacity(opacity: 0.38, ...)            // Opacity(opacity: Theme.opacities.disabled, ...)
/// color.withValues(alpha: 0.5)           // color.withValues(alpha: Theme.opacities.highlight)
/// Icon.heart(size: 32)                   // Icon.heart(size: Theme.sizes.icon.large)
/// ```
///
/// Only the views and the widgets of their `widgets/` folders are read:
/// a `Duration` of a provider or a service is a timeout, not a look. In a
/// screen too, a `Duration` is read only when it is given to a parameter
/// named after a duration, such as `duration:` or `reverseDuration:`: the
/// wait of a `Timer` or of a `Future.delayed` is not a look. A `SizedBox`
/// with a child, or with both a height and a width, sizes a widget and is
/// not a space; its `key:` does not count. A zero, as in
/// `EdgeInsets.only(left: 0, top: 8)`, stays. A color written inside a
/// reported `TextStyle` or `BoxShadow` is not reported again. A curve of
/// `Curves` is read only when it is given to a parameter named after a
/// curve, such as `curve:`, and an opacity only between 0 and 1, both left
/// out: they hide and show, which no value stands for. The tests and the generated
/// files are left out.
///
/// A padding is first matched whole against the paddings of `layout.dart`,
/// whatever its constructor: `EdgeInsets.symmetric(horizontal: 16,
/// vertical: 16)` is the `EdgeInsets.all(16)` of `page`. Only when none
/// gives the same sides is each number read from the spaces. The duration
/// of a `ThemeChangeAnimation` is not reported apart from it. An easing
/// is matched by its curve: a `Cubic` by its four numbers, a curve of
/// `Curves` by its name. The size of an icon is read from the group of icon
/// sizes, the class of `sizes.dart` that extends `FiberIconSizes`.
///
/// The message names the value of the theme that gives the same number,
/// or says that none does. The quick fix writes it, and imports what it
/// reads; for a space, it writes a `Gap` only once `fiber build` has
/// generated its constructor. A shadow, whose color cannot be matched, has
/// no quick fix.
final class NoHardcodedThemeValue extends AnalysisRule {
  /// The diagnostic: `{0}` is the value written, `{1}` what to write.
  static const LintCode code = LintCode(
    'no_hardcoded_theme_value',
    "'{0}' is written in a view or a widget instead of read from the theme.",
    correctionMessage: '{1}.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The longest value the message repeats whole.
  static const int _shownLength = 40;

  /// The rule, as the plugin registers it.
  NoHardcodedThemeValue()
    : super(
        name: 'no_hardcoded_theme_value',
        description:
            'A view or a widget reads its colors, styles, durations, radii, spaces, paddings, transitions, shadows, '
            'easings, borders, opacities and icon sizes from the theme.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    final visitor = _Visitor(rule: this, context: context);
    registry
      ..addInstanceCreationExpression(this, visitor)
      ..addPrefixedIdentifier(this, visitor)
      ..addPropertyAccess(this, visitor)
      ..addMethodInvocation(this, visitor);
  }

  /// [source], cut when it is longer than the message repeats.
  static String shown(String source) =>
      source.length > _shownLength ? '${source.substring(0, _shownLength)}...' : source;
}

/// Reports the values that break [NoHardcodedThemeValue].
final class _Visitor extends SimpleAstVisitor<void> {
  final NoHardcodedThemeValue rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) => _check(node);

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) => _check(node);

  @override
  void visitPropertyAccess(PropertyAccess node) => _check(node);

  @override
  void visitMethodInvocation(MethodInvocation node) => _check(node);

  void _check(Expression node) {
    final unit = context.currentUnit;
    final file = unit?.file;
    final path = file == null ? null : FeatureFolder.pathInPackage(file);
    if (unit == null || file == null || path == null || isGeneratedPath(path) || !ViewFile.isViewOrWidget(file.path)) {
      return;
    }
    final value = HardcodedThemeValue.of(node);
    if (value == null) return;
    rule.reportAtNode(
      node,
      arguments: <Object>[
        NoHardcodedThemeValue.shown(node.toSource()),
        value.suggestionIn(package: FeatureFolder.packageOf(file), content: unit.content),
      ],
    );
  }
}
