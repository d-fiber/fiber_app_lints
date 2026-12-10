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

/// A note on the first step of a scale of the theme written after a larger
/// one.
///
/// The spaces, the radii and the durations are scales, read from the
/// smallest to the largest, so the next step is found below the last one:
///
/// ```dart
/// double get small => 12;
/// double get tiny => 4;    // smaller than small, written after it
/// ```
///
/// A step is a value named with the words of a size or a speed only, such
/// as `tiny`, `extraSmall`, `medium`, `huge`, `full`, `fast` or
/// `slowest`, and written as a number, a sum or a product of numbers,
/// `double.infinity`, or a `Duration` of numbers, `Duration.zero` and the
/// shorthands `.zero` and `.new(...)` included. A
/// value named after what it is for, such as `gutter` or `cardRadius`, is
/// not a step: it may come anywhere, with any number. A value Fiber asks
/// for (`@override`), and one derived from another value, are not compared
/// either. The widths of the borders are a scale, and so is each group of
/// sizes, such as the sizes of the icons. The shadows, the opacities, the
/// easings, the layout and the transitions are no scales, and are not
/// read. A scale is
/// reported once, on its first step out of order, since the quick fix
/// sorts the whole scale: it moves each step in the places the steps take,
/// with its own lines, the comments right above it and the comment at the
/// end of its line. A comment set apart by a blank line, such as the title
/// of a section, stays where it is.
final class ThemeScaleOrder extends AnalysisRule {
  /// The diagnostic: `{0}` is the step, `{1}` the larger step above it.
  static const LintCode code = LintCode(
    'theme_scale_order',
    "The step '{0}' of the scale is smaller than '{1}', written before it.",
    correctionMessage: 'Write the steps of the scale from the smallest to the largest.',
    severity: DiagnosticSeverity.INFO,
  );

  /// The words a step of a scale is named with.
  static final List<String> sizeWords =
      'none zero hairline tiny mini micro little small smaller smallest medium mid middle normal regular default '
              'base standard large larger largest big bigger biggest huge giant massive enormous full max maximum min '
              'thin thinner thinnest thick thicker thickest '
              'minimum half double round pill instant immediate quick quicker quickest fast faster fastest slow slower '
              'slowest short shorter shortest long longer longest extra very super ultra x xx xxx xs xxs xxxs s sm m md '
              'l lg xl xxl xxxl'
          .split(' ');

  /// The rule, as the plugin registers it.
  ThemeScaleOrder()
    : super(
        name: 'theme_scale_order',
        description:
            'The steps of the spaces, radii, borders, sizes and durations go from the smallest to the largest.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(
      this,
      ThemeUnitVisitor(
        context: context,
        visitorFor: (part) => part.hasScales ? _Visitor(rule: this, part: part) : null,
      ),
    );
  }

  /// The steps of the scale [declaration], in the order they are written.
  static List<MethodDeclaration> stepsOf(ClassDeclaration declaration) => <MethodDeclaration>[
    for (final getter in ThemeValues.addedOf(declaration))
      if (_isStepName(getter.name.lexeme) && ThemeValues.numberOf(getter) != null) getter,
  ];

  /// [steps], sorted from the smallest to the largest, two equal steps in
  /// the order they are written.
  static List<MethodDeclaration> sorted(List<MethodDeclaration> steps) {
    final sorted = List<MethodDeclaration>.of(steps);
    _sortStably(sorted);
    return sorted;
  }

  /// Sorts [steps] in place by insertion, which keeps the order of two
  /// equal steps, unlike [List.sort].
  static void _sortStably(List<MethodDeclaration> steps) {
    for (var index = 1; index < steps.length; index++) {
      final step = steps[index];
      var place = index;
      while (place > 0 && _numberOf(steps[place - 1]) > _numberOf(step)) {
        steps[place] = steps[place - 1];
        place--;
      }
      steps[place] = step;
    }
  }

  static num _numberOf(MethodDeclaration step) => ThemeValues.numberOf(step) ?? 0;

  static bool _isStepName(String name) {
    final words = NameWords.of(name);
    return words.isNotEmpty && words.every((word) => sizeWords.contains(word.toLowerCase()));
  }
}

/// Reports the steps that break [ThemeScaleOrder].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeScaleOrder rule;
  final ThemePart part;

  _Visitor({required this.rule, required this.part});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    for (final declaration in part.scalesIn(node)) {
      _check(declaration);
    }
  }

  void _check(ClassDeclaration declaration) {
    MethodDeclaration? previous;
    for (final step in ThemeScaleOrder.stepsOf(declaration)) {
      if (previous != null && (ThemeValues.numberOf(step) ?? 0) < (ThemeValues.numberOf(previous) ?? 0)) {
        rule.reportAtToken(step.name, arguments: <Object>[step.name.lexeme, previous.name.lexeme]);
        return;
      }
      previous = step;
    }
  }
}
