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
import 'package:fiber_app_lints/src/strings/sharing/repeated_string.dart' as fiber show RepeatedString;
import 'package:fiber_app_lints/src/strings/sharing/string_chains.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_key.dart';
import 'package:fiber_app_lints/src/strings/usage/string_usage.dart';

/// A warning on a text written on two rows of the CSV file, where the code
/// reads it.
///
/// `tasks;settings;Settings;Réglages` and `settings;title;Settings;Réglages`
/// say the same thing in every language: one row of the group `common`
/// says it once, and is translated once.
///
/// Bad, then good:
///
/// ```dart
/// Text(S.tasks.settings)   // and S.settings.title elsewhere
///
/// Text(S.common.settings)  // common;settings;Settings;Réglages
/// ```
///
/// The correction first proposes to read a string that already says it:
/// the row of `common` when there is one, or the other row. When several
/// features say it, the quick fix moves the rows to `common`, renames every chain of `lib/`
/// and `test/` that read them, and writes `lib/gen/app/strings.g.dart` again;
/// `fiber strings common` does it for every repeated text. Rows whose
/// texts differ in one language are not repeated: the same English word
/// may need two translations.
final class RepeatedString extends AnalysisRule {
  /// The diagnostic: `{0}` is the chain, `{1}` the others with its texts,
  /// `{2}` the correction: read a string that already exists first, and
  /// move them to `common` only when several features say it.
  static const LintCode code = LintCode(
    'repeated_string',
    '{0} has the same texts as {1}.',
    correctionMessage: '{2}',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The correction when [target], a row of `common`, already says it.
  static String reuseCommon(String target) => 'Read $target, which already says it, and remove this row.';

  /// The correction when no row of `common` says it yet: [others] are the
  /// rows that say it, [target] the row of `common` they would move to.
  static String reuseOrMove({required String others, required String target}) =>
      'Read $others in place of this row and remove it, or, when several '
      'features say it, move them to one row of common, $target, with the '
      'quick fix or fiber strings common: every use is renamed.';

  /// The rule, as the plugin registers it.
  RepeatedString() : super(name: 'repeated_string', description: 'A text of the app is written on one row only.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the chains that break [RepeatedString].
final class _Visitor extends SimpleAstVisitor<void> {
  final RepeatedString rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final unit = context.currentUnit;
    final path = unit == null ? null : FeatureFolder.pathInPackage(unit.file);
    if (unit == null || path == null || path.startsWith('lib/gen/')) return;
    final strings = AppStrings.of(unit.file);
    if (strings == null) return;
    final families = <StringKey, fiber.RepeatedString>{
      for (final family in strings.repeated)
        for (final key in family.moved) key: family,
    };
    if (families.isEmpty) return;
    for (final chain in StringChains.of(unit.content).reading(families.keys.toSet())) {
      final usage = chain.usage;
      if (usage is! SingleStringUsage) continue;
      final family = families[usage.key]!;
      final others = family.keys.where((key) => key != usage.key).map((key) => key.chain).join(', ');
      rule.reportAtOffset(
        chain.offset,
        chain.length,
        arguments: <Object>[
          usage.key.chain,
          others,
          if (family.keys.contains(family.target))
            RepeatedString.reuseCommon(family.target.chain)
          else
            RepeatedString.reuseOrMove(others: others, target: family.target.chain),
        ],
      );
    }
  }
}
