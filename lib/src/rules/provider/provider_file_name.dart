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
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';

/// A warning on a provider whose file does not end with `_provider.dart`.
///
/// The name of a file then says what it holds, and the providers of an app
/// are found by their name alone.
///
/// Bad, then good:
///
/// ```text
/// lib/src/features/tasks/tasks_view_model.dart
///
/// lib/src/features/tasks/tasks_provider.dart
/// ```
final class ProviderFileName extends AnalysisRule {
  /// The diagnostic: `{0}` is the provider, `{1}` the name of its file.
  static const LintCode code = LintCode(
    'provider_file_name',
    "'{0}' is a provider, so its file ends with _provider.dart.",
    correctionMessage: 'Rename the file to {1}.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ProviderFileName()
    : super(
        name: 'provider_file_name',
        description: 'The file of a provider ends with _provider.dart.',
      );

  @override
  LintCode get diagnosticCode => code;

  /// The file of a provider named [name], whose name `provider_naming`
  /// accepts back: `http_client_provider.dart` for `HttpClientProvider`,
  /// `HTTPClientProvider`, `HttpClientViewModel` or `_HttpClient`.
  static String fileNameOf(String name) {
    final base = name
        .replaceFirst(RegExp('^_+'), '')
        .replaceFirst(RegExp(r'(Provider|ViewModel)$'), '');
    final snake = base.replaceAllMapped(
      RegExp('(?<=[a-z0-9])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])'),
      (match) => '_',
    );
    return '${snake.toLowerCase()}${ProviderFile.suffix}';
  }

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the providers that break [ProviderFileName].
final class _Visitor extends SimpleAstVisitor<void> {
  final ProviderFileName rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final path = context.currentUnit?.file.path ?? '';
    if (path.endsWith(ProviderFile.suffix) || path.endsWith('.g.dart')) return;
    for (final provider in ProviderFile.providersOf(node)) {
      rule.reportAtToken(
        provider.declaration.namePart.typeName,
        arguments: <Object>[
          provider.name,
          ProviderFileName.fileNameOf(provider.name),
        ],
      );
    }
  }
}
