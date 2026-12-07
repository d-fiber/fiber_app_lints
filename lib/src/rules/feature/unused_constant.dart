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
import 'package:fiber_app_lints/src/analysis/code/lib_uses.dart';
import 'package:fiber_app_lints/src/analysis/code/top_constants.dart';

/// A warning on a public top-level constant of a view, a widget of
/// `widgets/` or a provider that no code of `lib/` uses.
///
/// A constant nobody reads is a value kept up to date for nothing, and the
/// next reader wonders where it shows. Dart already warns about a private
/// one; this rule covers the public ones, which Dart cannot judge.
///
/// ```dart
/// // settings/settings_view.dart
/// const String supportEmail = 'help@fiber.dev'; // read nowhere: remove it
/// ```
///
/// A use is a name in the code of the file, of its parts or of another
/// file of `lib/`. A file that exports the file counts as a use too. A
/// name in a comment, in the text of a string or in a test does not. A
/// quick fix removes the constant.
///
/// The rule reads the files of `lib/` when the file is analyzed. In the
/// editor, a file changed since is seen the next time the file is opened;
/// `dart analyze` always sees every file.
final class UnusedConstant extends AnalysisRule {
  /// The diagnostic: `{0}` is the constant.
  static const LintCode code = LintCode(
    'unused_constant',
    "'{0}' is never used.",
    correctionMessage: 'Remove it.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UnusedConstant()
    : super(
        name: 'unused_constant',
        description:
            'Every public constant of a view, a widget or a provider is used.',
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

/// Reports the constants that break [UnusedConstant].
final class _Visitor extends SimpleAstVisitor<void> {
  final UnusedConstant rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    if (!TopConstants.isChecked(context)) return;
    final units = context.allUnits;
    final read = TopConstants.readIn(units.map((unit) => unit.unit));
    final unread = <VariableDeclaration>[
      for (final variable in TopConstants.publicOf(node))
        if (!read.contains(TopConstants.elementOf(variable))) variable,
    ];
    if (unread.isEmpty) return;
    final uses = LibUses.around(
      file: context.definingUnit.file,
      own: <String>{for (final unit in units) unit.file.path},
    );
    if (uses.isExported) return;
    for (final variable in unread) {
      if (uses.names(variable.name.lexeme)) continue;
      rule.reportAtToken(
        variable.name,
        arguments: <Object>[variable.name.lexeme],
      );
    }
  }
}
