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
import 'package:path/path.dart' as p;

/// A warning on a provider, or its state, that does not take the name of
/// its file: `counter_provider.dart` holds `CounterProvider` and
/// `CounterState`.
///
/// The file, the provider and the state then share one name, and each one
/// is found from the others.
///
/// Bad, then good, in `counter_provider.dart`:
///
/// ```dart
/// final class Counter extends ProviderNotifier<CountState> {}
///
/// final class CounterProvider extends ProviderNotifier<CounterState> {}
/// ```
final class ProviderNaming extends AnalysisRule {
  /// The diagnostic: `{0}` is the name written, `{1}` the expected one,
  /// `{2}` the file.
  static const LintCode code = LintCode(
    'provider_naming',
    "'{0}' is in {2}, so it is named '{1}'.",
    correctionMessage:
        "Rename it to '{1}': a provider and its state take the name of their "
        'file.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ProviderNaming()
    : super(
        name: 'provider_naming',
        description:
            'A provider and its state take the name of their file: '
            'CounterProvider and CounterState in counter_provider.dart.',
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

/// Reports the names that break [ProviderNaming].
final class _Visitor extends SimpleAstVisitor<void> {
  final ProviderNaming rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final path = context.currentUnit?.file.path ?? '';
    final providerName = ProviderFile.providerNameOf(path);
    final stateName = ProviderFile.stateNameOf(path);
    if (providerName == null ||
        stateName == null ||
        providerName == 'Provider') {
      return;
    }
    final file = p.basename(path);
    for (final provider in ProviderFile.providersOf(node)) {
      if (provider.name != providerName) {
        rule.reportAtToken(
          provider.declaration.namePart.typeName,
          arguments: <Object>[provider.name, providerName, file],
        );
      }
      if (provider.stateName != stateName &&
          !ProviderFile.isFramework(provider.state.element)) {
        rule.reportAtOffset(
          provider.stateOffset,
          provider.stateLength,
          arguments: <Object>[provider.stateName, stateName, file],
        );
      }
    }
  }
}
