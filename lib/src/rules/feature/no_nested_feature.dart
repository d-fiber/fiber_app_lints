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

/// A warning on a feature inside the folder of another feature: a folder
/// holds a view and its provider, or the folders of other features, never
/// both.
///
/// A folder of features groups the screens of one domain, side by side,
/// and each screen is found at the same depth as its siblings.
///
/// Bad, then good:
///
/// ```text
/// lib/src/features/example/example_view.dart
/// lib/src/features/example/example_provider.dart
/// lib/src/features/example/subdir/subdir_view.dart
/// lib/src/features/example/subdir/subdir_provider.dart
///
/// lib/src/features/example/subdir/subdir_view.dart
/// lib/src/features/example/subdir/subdir_provider.dart
/// lib/src/features/example/subdir2/subdir2_view.dart
/// lib/src/features/example/subdir2/subdir2_provider.dart
/// ```
final class NoNestedFeature extends AnalysisRule {
  /// The diagnostic: `{0}` is the file, `{1}` what is wrong with its
  /// folder.
  static const LintCode code = LintCode(
    'no_nested_feature',
    '{0} {1}.',
    correctionMessage:
        'A folder holds one feature or the folders of other features: move '
        'the view and the provider of the outer folder to a folder of their '
        'own, next to the others.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  NoNestedFeature()
    : super(
        name: 'no_nested_feature',
        description:
            'A folder holds a feature or the folders of other features, not '
            'both.',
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

/// Reports the files that break [NoNestedFeature].
final class _Visitor extends SimpleAstVisitor<void> {
  final NoNestedFeature rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    if (file == null || !FeatureFolder.isFeatureFile(file.path)) return;
    final features = FeatureFolder.featuresOf(file);
    final declaration = FeatureFolder.declarationOf(
      unit: node,
      name: file.shortName,
    );
    if (features == null || declaration == null) return;
    final outer = FeatureFolder.ancestorsOf(
      folder: file.parent,
      features: features,
    ).where(FeatureFolder.holdsFeature).firstOrNull;
    final inner = outer == null
        ? FeatureFolder.nestedFeaturesOf(file.parent).firstOrNull
        : null;
    final String problem;
    if (outer != null) {
      problem = 'is inside ${outer.shortName}/, which holds a feature';
    } else if (inner != null) {
      problem = 'is next to ${inner.shortName}/, which holds another feature';
    } else {
      return;
    }
    rule.reportAtToken(
      declaration.namePart.typeName,
      arguments: <Object>[file.shortName, problem],
    );
  }
}
