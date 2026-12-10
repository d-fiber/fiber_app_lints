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
import 'package:fiber_lint_foundation/lint_foundation.dart';

/// An error on a value of the theme that is not a getter with `=>`: a
/// field, a getter with a block body, or an `external` getter.
///
/// A value of the theme is read each time a screen draws, so a color
/// follows the light or dark mode shown at that moment. A field is
/// computed once; a getter `=>` is one line that says what the value is:
///
/// ```dart
/// final double small = 4;                 // double get small => 4;
/// Color get link { return const ...; }    // Color get link => const ...;
/// ```
///
/// The `static const` parts of `Theme` are not values, and stay fields. A
/// block body that only returns a value is left to `prefer_arrow_body`,
/// which reports it and whose quick fix writes it with `=>`, so one mistake
/// gets one diagnostic.
final class ThemeValueGetter extends AnalysisRule {
  /// The diagnostic: `{0}` is the value, `{1}` how it is written.
  static const LintCode code = LintCode(
    'theme_value_getter',
    "The value '{0}' of the theme is {1}.",
    correctionMessage: 'Write each value of the theme as a getter with =>, such as double get small => 4;.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The rule, as the plugin registers it.
  ThemeValueGetter()
    : super(name: 'theme_value_getter', description: 'Each value of the theme is a getter written with =>.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(
      this,
      ThemeUnitVisitor(
        context: context,
        visitorFor: (part) => _Visitor(rule: this, context: context),
      ),
    );
  }
}

/// Reports the values that break [ThemeValueGetter].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeValueGetter rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    for (final member in node.body.members) {
      if (member is FieldDeclaration && !member.isStatic) {
        for (final variable in member.fields.variables) {
          rule.reportAtToken(variable.name, arguments: <Object>[variable.name.lexeme, 'a field']);
        }
      }
    }
    for (final getter in ThemeValues.gettersOf(node)) {
      final body = getter.body;
      final String? issue;
      if (body is ExpressionFunctionBody) {
        issue = null;
      } else if (getter.externalKeyword != null) {
        issue = 'an external getter';
      } else if (body is BlockFunctionBody) {
        issue = ArrowBody.of(body: body, typeSystem: context.typeSystem) == null ? 'a getter with a block body' : null;
      } else {
        issue = 'a getter without a body';
      }
      if (issue != null) rule.reportAtToken(getter.name, arguments: <Object>[getter.name.lexeme, issue]);
    }
  }
}
