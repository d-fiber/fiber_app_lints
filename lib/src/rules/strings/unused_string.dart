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
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/strings/app_strings.dart';

/// A warning on a row of `lib/src/common/strings/strings.csv` that no file
/// of `lib/` reads.
///
/// The analyzer reads Dart files only, so the warning shows on
/// `lib/main.dart`, one for each unused row, with its line in the CSV
/// file. The quick fix removes the row and writes `lib/gen/strings.g.dart`
/// again; `fiber strings clean` removes them all.
///
/// ```text
/// tasks;remove;Remove;Supprimer   <- S.tasks.remove, read nowhere
/// ```
///
/// A text nobody reads is still translated into every language, and the
/// file of the texts grows with what the app no longer shows.
final class UnusedString extends AnalysisRule {
  /// The diagnostic: `{0}` is the chain, `{1}` its line in the CSV file.
  static const LintCode code = LintCode(
    'unused_string',
    '{0} is read by no file of lib/ '
        '(line {1} of lib/src/common/strings/strings.csv).',
    correctionMessage:
        'Remove its row, with the quick fix or fiber strings clean, or use it.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UnusedString()
    : super(
        name: 'unused_string',
        description: 'Every row of the CSV file of the texts is read.',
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
}

/// Reports the rows that break [UnusedString], on `lib/main.dart`.
final class _Visitor extends SimpleAstVisitor<void> {
  final UnusedString rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    if (file == null || FeatureFolder.pathInPackage(file) != 'lib/main.dart') {
      return;
    }
    final strings = AppStrings.of(file);
    if (strings == null) return;
    final at = node.directives.firstOrNull ?? node.declarations.firstOrNull;
    for (final key in strings.unused) {
      final row = strings.table.rows[key];
      if (row == null) continue;
      rule.reportAtOffset(
        at?.offset ?? 0,
        at?.length ?? 0,
        arguments: <Object>[key.chain, row.line.value],
      );
    }
  }
}
