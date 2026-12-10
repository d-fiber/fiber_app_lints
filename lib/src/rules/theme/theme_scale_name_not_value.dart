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
import 'package:fiber_app_lints/src/analysis/theme/name_words.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_values.dart';

/// An error on a space, a radius, a width of border, an opacity, a size or
/// a duration of the theme named after its number: `size16`, `radius8`,
/// `d300`, `alpha50`, `icon24`.
///
/// A screen reads `Theme.spacing.medium` for what the space is for. Once
/// the design moves `medium` from 16 to 20, every screen follows; a
/// `size16` that gives 20 lies, and one that stays 16 has to be renamed in
/// every screen:
///
/// ```dart
/// double get size16 => 16; // double get medium => 16;
/// ```
///
/// A name with a digit is reported in `spacing.dart`, `radii.dart`,
/// `borders.dart`, `opacities.dart`, `sizes.dart`, its groups included,
/// and `durations.dart`. A single digit that counts the `x` of a size is a
/// rank, as in `x2Large`, `xl2` or `xs3`, and is not reported; any other
/// digit is, `h1` or `size16`. The fonts are left out: the `1` of `title1`
/// or `body2` is a rank, not a size.
final class ThemeScaleNameNotValue extends AnalysisRule {
  /// The diagnostic: `{0}` is the name.
  static const LintCode code = LintCode(
    'theme_scale_name_not_value',
    "The value '{0}' of the theme is named after its number.",
    correctionMessage: 'Name it after its place in the scale, such as small, medium or large.',
    severity: DiagnosticSeverity.ERROR,
  );

  static final RegExp _digit = RegExp('[0-9]');

  /// The words of a size a single digit may count: `x2`, `xl2`, `2xs`.
  static const List<String> _xs = <String>['x', 'xl', 'xs', 'xx', 'xxl', 'xxs'];

  /// The rule, as the plugin registers it.
  ThemeScaleNameNotValue()
    : super(
        name: 'theme_scale_name_not_value',
        description:
            'The spaces, radii, borders, opacities, sizes and durations of the theme are named after their place in '
            'the scale.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(
      this,
      ThemeUnitVisitor(
        context: context,
        visitorFor: (part) => part.hasScales || part == ThemePart.opacities ? _Visitor(rule: this, part: part) : null,
      ),
    );
  }

  /// Whether [name] holds a digit that is not the rank of an `x`.
  static bool holdsDigit(String name) {
    final words = NameWords.of(name);
    for (var index = 0; index < words.length; index++) {
      final word = words[index];
      if (!_digit.hasMatch(word)) continue;
      final before = index > 0 ? words[index - 1].toLowerCase() : '';
      final after = index + 1 < words.length ? words[index + 1].toLowerCase() : '';
      if (word.length != 1 || (!_xs.contains(before) && !_xs.contains(after))) return true;
    }
    return false;
  }
}

/// Reports the names that break [ThemeScaleNameNotValue].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeScaleNameNotValue rule;
  final ThemePart part;

  _Visitor({required this.rule, required this.part});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final declarations = part.isScale
        ? part.scalesIn(node)
        : <ClassDeclaration>[?part.classIn(node), ...part.scalesIn(node)];
    for (final getter in <MethodDeclaration>[
      for (final declaration in declarations) ...ThemeValues.gettersOf(declaration),
    ]) {
      if (ThemeScaleNameNotValue.holdsDigit(getter.name.lexeme)) {
        rule.reportAtToken(getter.name, arguments: <Object>[getter.name.lexeme]);
      }
    }
  }
}
