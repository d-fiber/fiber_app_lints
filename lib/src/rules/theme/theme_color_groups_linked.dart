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
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_values.dart';

/// A warning on a group of colors of `colors.dart` that no getter of
/// `Colors` gives, or a group of sizes of `sizes.dart` that no getter of
/// `Sizes` gives.
///
/// A screen reads a color through `Theme.colors`, such as
/// `Theme.colors.feedback.error`, and a size through `Theme.sizes`, such as
/// `Theme.sizes.control.medium`. A group the part does not give cannot be
/// read that way, so its values are kept up to date for nothing:
///
/// ```dart
/// final class Colors extends FiberColors {
///   FeedbackColors get feedback => const FeedbackColors();
/// }
///
/// final class ChartColors { ... } // given by no getter of Colors
///
/// final class BadgeSizes { ... }  // in sizes.dart, given by no getter of Sizes
/// ```
///
/// A group created by a getter declared with another type, such as
/// `FiberActionColors get action => const ActionColors();`, is reported
/// too: `Theme.colors.action` then reads the colors of `FiberActionColors`
/// only, and the colors the group adds are out of reach. A size of
/// `Sizes` itself, such as `double get content => 720;`, is no group and
/// is left alone; any other getter of `Colors` or `Sizes` that gives no
/// group of the file is reported by `theme_value_type`. The quick fix
/// removes a group nothing names, in the file or in `lib/` and `test/`; a
/// group still named somewhere, such as one another group extends, is
/// left to the author.
final class ThemeColorGroupsLinked extends AnalysisRule {
  /// The diagnostic: `{0}` is the group, `{1}` how it is given.
  static const LintCode code = LintCode(
    'theme_color_groups_linked',
    "The group '{0}' is {1}.",
    correctionMessage:
        'Give it with a getter of its part declared with its type, such as ChartColors get chart => const '
        'ChartColors(); in Colors, or remove it.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ThemeColorGroupsLinked()
    : super(
        name: 'theme_color_groups_linked',
        description: 'Each group of colors or of sizes is given by a getter of Colors or of Sizes.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(
      this,
      ThemeUnitVisitor(
        context: context,
        visitorFor: (part) => part.isGrouped ? _Visitor(rule: this, part: part) : null,
      ),
    );
  }
}

/// Reports the groups that break [ThemeColorGroupsLinked].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeColorGroupsLinked rule;
  final ThemePart part;

  _Visitor({required this.rule, required this.part});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final holder = part.classIn(node);
    if (holder == null) return;
    final getters = ThemeValues.gettersOf(holder);
    final given = <String>[
      for (final getter in getters)
        if (getter.declaredFragment?.element.returnType case final InterfaceType type) type.element.name ?? '',
    ];
    for (final declaration in node.declarations.whereType<ClassDeclaration>()) {
      final name = declaration.namePart.typeName;
      if (ThemePart.extendedBy(declaration) != null || given.contains(name.lexeme) || name.lexeme == part.className) {
        continue;
      }
      final creator = getters.where((getter) => _creates(getter: getter, group: name.lexeme)).firstOrNull;
      final declared = creator?.declaredFragment?.element.returnType.getDisplayString();
      rule.reportAtToken(
        name,
        arguments: <Object>[
          name.lexeme,
          creator == null
              ? 'given by no getter of ${part.className}'
              : "given by '${creator.name.lexeme}' as $declared, so its own ${part.name} are out of reach: declare "
                    "'${creator.name.lexeme}' as ${name.lexeme}",
        ],
      );
    }
  }

  /// Whether the value of [getter] creates the group named [group].
  static bool _creates({required MethodDeclaration getter, required String group}) =>
      switch (ThemeValues.valueOf(getter)?.unParenthesized) {
        InstanceCreationExpression(:final constructorName) => constructorName.type.name.lexeme == group,
        _ => false,
      };
}
