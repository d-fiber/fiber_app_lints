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

/// A warning on a public top-level constant of a view or a provider that
/// only its own file uses.
///
/// A public name is a promise to the rest of the app. A constant only its
/// file reads is a detail of that file: private, it cannot be used by
/// mistake elsewhere, and Dart tells when it is no longer used.
///
/// Bad, then good:
///
/// ```dart
/// // settings/settings_view.dart
/// const double gap = 8; // read by SettingsView only
///
/// const double _gap = 8;
/// ```
///
/// A use in a part of the file counts as its own file; a use in another
/// file of `lib/`, or an export of the file, keeps the constant public. A
/// use in a test does not. A quick fix renames the constant and its uses.
///
/// A file of `widgets/` is left to `one_widget_per_file`, which asks for
/// all of its declarations but the widget to be private.
final class PublicConstantUsedLocally extends AnalysisRule {
  /// The diagnostic: `{0}` is the constant.
  static const LintCode code = LintCode(
    'public_constant_used_locally',
    "'{0}' is only used in this file.",
    correctionMessage: "Make it private: '_{0}'.",
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  PublicConstantUsedLocally()
    : super(
        name: 'public_constant_used_locally',
        description:
            'A constant of a view or a provider that only its file uses is '
            'private.',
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

/// Reports the constants that break [PublicConstantUsedLocally].
final class _Visitor extends SimpleAstVisitor<void> {
  final PublicConstantUsedLocally rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    if (!TopConstants.isChecked(context) || TopConstants.isWidget(context)) {
      return;
    }
    final units = context.allUnits;
    final read = TopConstants.readIn(units.map((unit) => unit.unit));
    final local = <VariableDeclaration>[
      for (final variable in TopConstants.publicOf(node))
        if (read.contains(TopConstants.elementOf(variable))) variable,
    ];
    if (local.isEmpty) return;
    final uses = LibUses.around(
      file: context.definingUnit.file,
      own: <String>{for (final unit in units) unit.file.path},
    );
    if (uses.isExported) return;
    for (final variable in local) {
      if (uses.names(variable.name.lexeme)) continue;
      rule.reportAtToken(
        variable.name,
        arguments: <Object>[variable.name.lexeme],
      );
    }
  }
}
