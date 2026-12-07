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
import 'package:fiber_app_lints/src/analysis/code/top_constants.dart';

/// A warning on a top-level constant declared below a class, an enum, an
/// extension, a function or any other declaration, in a view, a widget of
/// `widgets/` or a provider.
///
/// The constants of a file are the values its code is built on. Right
/// after the imports, they are read first and found at once, instead of
/// hiding between two classes.
///
/// Bad, then good:
///
/// ```dart
/// // settings/settings_view.dart
/// @NavigatorView(name: 'settings')
/// final class SettingsView extends StatelessWidget { ... }
///
/// const double _gap = 8;
///
/// // settings/settings_view.dart
/// const double _gap = 8;
///
/// @NavigatorView(name: 'settings')
/// final class SettingsView extends StatelessWidget { ... }
/// ```
///
/// A quick fix moves every constant of the file that is too low to the
/// top, in the order they were written.
final class ConstantsAtTop extends AnalysisRule {
  /// The diagnostic: `{0}` is the constant.
  static const LintCode code = LintCode(
    'constants_at_top',
    "'{0}' is declared below other declarations.",
    correctionMessage: 'Move it to the top of the file, after the imports.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ConstantsAtTop()
    : super(
        name: 'constants_at_top',
        description:
            'The constants of a view, a widget or a provider come first.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }

  /// The top-level variables of [unit] declared below another kind of
  /// declaration, in the order of the file.
  static List<TopLevelVariableDeclaration> misplacedIn(CompilationUnit unit) {
    final misplaced = <TopLevelVariableDeclaration>[];
    var below = false;
    for (final declaration in unit.declarations) {
      if (declaration is! TopLevelVariableDeclaration) {
        below = true;
      } else if (below) {
        misplaced.add(declaration);
      }
    }
    return misplaced;
  }
}

/// Reports the constants that break [ConstantsAtTop].
final class _Visitor extends SimpleAstVisitor<void> {
  final ConstantsAtTop rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    if (!TopConstants.isChecked(context)) return;
    for (final declaration in ConstantsAtTop.misplacedIn(node)) {
      final name = declaration.variables.variables.first.name;
      rule.reportAtToken(name, arguments: <Object>[name.lexeme]);
    }
  }
}
