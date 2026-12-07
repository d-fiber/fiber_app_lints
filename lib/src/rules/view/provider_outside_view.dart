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
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a provider used outside a view: a provider is created and
/// read in a file whose name ends with `_view.dart`.
///
/// A screen is then its view and its provider, and nothing else reaches
/// into the provider of another screen.
///
/// Bad, in `task_tile.dart`:
///
/// ```dart
/// onTap: () => context.read<TasksProvider>().toggle(task),
/// ```
///
/// Good: `tasks_view.dart` reads `TasksProvider` and gives the tile a
/// callback, `onToggle: () => provider.toggle(task)`.
final class ProviderOutsideView extends AnalysisRule {
  /// The diagnostic: `{0}` is the provider.
  static const LintCode code = LintCode(
    'provider_outside_view',
    "'{0}' is used outside a view.",
    correctionMessage:
        'Use it in a file that ends with _view.dart, and give this widget '
        'the values and the callbacks it needs.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ProviderOutsideView()
    : super(
        name: 'provider_outside_view',
        description: 'A provider is used in a file that ends with _view.dart.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    registry.addNamedType(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the uses that break [ProviderOutsideView].
final class _Visitor extends SimpleAstVisitor<void> {
  final ProviderOutsideView rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitNamedType(NamedType node) {
    final written = node.element;
    final element = written is TypeAliasElement ? node.type?.element : written;
    final path = context.currentUnit?.file.path ?? '';
    final library = context.definingUnit.file.path;
    if (element == null ||
        !ProviderFile.isProvider(element) ||
        ViewFile.isView(path) ||
        ViewFile.isView(library) ||
        path.endsWith(ProviderFile.suffix) ||
        library.endsWith(ProviderFile.suffix) ||
        path.endsWith('.g.dart')) {
      return;
    }
    rule.reportAtNode(node, arguments: <Object>[node.name.lexeme]);
  }
}
