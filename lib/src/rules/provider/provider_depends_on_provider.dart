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
import 'package:path/path.dart' as p;

/// A warning on a provider created by another provider, or by the view of
/// another feature.
///
/// Each screen creates its own provider, once. A second `DashboardProvider`
/// created by the counter of the cache is a separate copy: it listens to
/// the services a second time, and its state is not the one the dashboard
/// shows. The provider that depends on another one receives it, read from
/// the screen that already holds it:
///
/// ```dart
/// // lib/src/features/lab/cache_meter/cache_meter_view.dart
/// Provider(create: (_) => DashboardProvider(), ...)
///
/// Provider(create: (context) => CacheMeterProvider(context.read<DashboardProvider>()), ...)
/// ```
///
/// `CacheMeterProvider` then follows it with `listenTo`. When no screen
/// above holds it, the value comes from the observable of the service
/// that the other provider reads. A provider created by the view of its
/// own feature, by `main.dart`, or by a test is not reported.
final class ProviderDependsOnProvider extends AnalysisRule {
  /// The diagnostic: `{0}` is the provider created, `{1}` who creates it.
  static const LintCode code = LintCode(
    'provider_depends_on_provider',
    "'{0}' is created by {1}, as a second copy.",
    correctionMessage:
        'Read the one its screen holds with context.read and follow it with '
        'listenTo, or read the observable of its service.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ProviderDependsOnProvider()
    : super(
        name: 'provider_depends_on_provider',
        description: 'A provider is created by the view of its feature only, never by another provider.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory) return;
    registry.addInstanceCreationExpression(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the providers that break [ProviderDependsOnProvider].
final class _Visitor extends SimpleAstVisitor<void> {
  final ProviderDependsOnProvider rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final created = node.constructorName.type.element;
    final file = context.currentUnit?.file;
    if (created == null || file == null || !ProviderFile.isProvider(created)) return;
    final path = FeatureFolder.pathInPackage(file);
    if (path == null || !path.startsWith('${FeatureFolder.features}/')) return;
    final name = node.constructorName.type.name.lexeme;
    if (path.endsWith(ProviderFile.suffix)) {
      final owner = node.thisOrAncestorOfType<ClassDeclaration>()?.namePart.typeName.lexeme;
      if (owner == name) return;
      rule.reportAtNode(node, arguments: <Object>[name, "the provider '${owner ?? p.basename(path)}'"]);
      return;
    }
    if (!ViewFile.isView(path)) return;
    final declared = created.library?.firstFragment.source.fullName;
    if (declared == null || p.dirname(declared) == p.dirname(file.path)) return;
    rule.reportAtNode(node, arguments: <Object>[name, "the view of another feature, '${p.basename(path)}'"]);
  }
}
