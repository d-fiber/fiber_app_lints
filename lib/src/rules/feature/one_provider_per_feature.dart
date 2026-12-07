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
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';

/// A warning on a provider that shares its folder with another provider: a
/// feature is one folder with one view and one provider.
///
/// The provider of a screen is then the one next to its view, and a second
/// screen of the same domain gets a folder of its own.
///
/// Bad, then good:
///
/// ```text
/// lib/src/features/tasks/tasks_provider.dart
/// lib/src/features/tasks/add_task_provider.dart
///
/// lib/src/features/tasks/tasks/tasks_provider.dart
/// lib/src/features/tasks/add_task/add_task_provider.dart
/// ```
final class OneProviderPerFeature extends AnalysisRule {
  /// The diagnostic: `{0}` is the provider, `{1}` the other providers of
  /// its folder.
  static const LintCode code = LintCode(
    'one_provider_per_feature',
    "'{0}' shares its folder with {1}.",
    correctionMessage:
        'Move it with its view and its widgets to a folder of their own.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  OneProviderPerFeature()
    : super(
        name: 'one_provider_per_feature',
        description: 'A folder holds one provider, next to its view.',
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

/// Reports the providers that break [OneProviderPerFeature].
final class _Visitor extends SimpleAstVisitor<void> {
  final OneProviderPerFeature rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    if (file == null || file.path.endsWith('.g.dart')) return;
    final providers = ProviderFile.providersOf(node);
    if (providers.isEmpty) return;
    final ownUnits = <String>{
      for (final unit in context.allUnits) unit.file.path,
    };
    final files = <String>[
      for (final child in file.parent.getChildren())
        if (child is File &&
            !ownUnits.contains(child.path) &&
            child.shortName.endsWith(ProviderFile.suffix))
          child.shortName,
    ]..sort();
    for (final provider in providers) {
      final others = <String>[
        for (final other in providers)
          if (!identical(other, provider)) other.name,
        ...files,
      ];
      if (others.isEmpty) continue;
      rule.reportAtToken(
        provider.declaration.namePart.typeName,
        arguments: <Object>[provider.name, others.join(', ')],
      );
    }
  }
}
