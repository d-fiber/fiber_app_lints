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
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a view without its provider next to it, or a provider
/// without its view: a feature is a couple, `settings_view.dart` and
/// `settings_provider.dart`, in one folder.
///
/// The view shows and the provider decides, so one never goes without the
/// other, and the name of the folder's files says which screen they make.
///
/// Bad, then good:
///
/// ```text
/// lib/src/features/settings/settings_view.dart
/// lib/src/features/settings/preferences_provider.dart
///
/// lib/src/features/settings/settings_view.dart
/// lib/src/features/settings/settings_provider.dart
/// ```
final class ViewProviderPair extends AnalysisRule {
  /// The diagnostic: `{0}` is the file, `{1}` the file it goes with.
  static const LintCode code = LintCode(
    'view_provider_pair',
    '{0} has no {1} next to it.',
    correctionMessage:
        'A feature is a view and its provider in one folder: add {1}, or '
        'rename the file that plays its part.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ViewProviderPair()
    : super(
        name: 'view_provider_pair',
        description: 'A view and its provider live together in one folder.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the files that break [ViewProviderPair].
final class _Visitor extends SimpleAstVisitor<void> {
  final ViewProviderPair rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    final base = file == null ? null : FeatureFolder.baseOf(file.shortName);
    final declaration = file == null
        ? null
        : FeatureFolder.declarationOf(unit: node, name: file.shortName);
    if (file == null ||
        base == null ||
        declaration == null ||
        declaration.abstractKeyword != null) {
      return;
    }
    final partner = ViewFile.isView(file.path)
        ? '$base${ProviderFile.suffix}'
        : '$base${ViewFile.suffix}';
    if (file.parent.getFile(partner).exists) return;
    rule.reportAtToken(
      declaration.namePart.typeName,
      arguments: <Object>[file.shortName, partner],
    );
  }
}
