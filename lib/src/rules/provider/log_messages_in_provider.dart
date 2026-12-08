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
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/provider/log_groups.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';

/// A warning on a group of log messages, a class annotated with
/// `@LogMessages`, declared in a file that declares no provider: a view, a
/// widget, a state of its own file, a helper.
///
/// In the app, a view calls its provider, and the provider decides what is
/// worth a log entry. Its messages are then declared where they are
/// written, in the file of the provider, above its state.
///
/// Bad, then good:
///
/// ```text
/// lib/src/features/tasks/tasks/tasks_view.dart      TaskListLogs, TasksView
///
/// lib/src/features/tasks/tasks/tasks_provider.dart  TaskListLogs, then
///                                                   TasksState, then
///                                                   TasksProvider
/// ```
final class LogMessagesInProvider extends AnalysisRule {
  /// The diagnostic: `{0}` is the group, `{1}` the file of the provider it
  /// goes to.
  static const LintCode code = LintCode(
    'log_messages_in_provider',
    "'{0}' declares log messages outside the file of a provider.",
    correctionMessage:
        'Declare the log messages of the app in the file of its provider, '
        "above its state: move '{0}' to {1}.",
    severity: DiagnosticSeverity.WARNING,
  );

  /// Where a group goes when the folder of its file holds no single
  /// provider.
  static const String anyProvider = 'the file of the provider that writes them';

  /// The rule, as the plugin registers it.
  LogMessagesInProvider()
    : super(
        name: 'log_messages_in_provider',
        description:
            'The log messages of the app are declared in the file of a '
            'provider.',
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

/// Reports the groups that break [LogMessagesInProvider].
final class _Visitor extends SimpleAstVisitor<void> {
  final LogMessagesInProvider rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    if (file == null ||
        file.path.endsWith('.g.dart') ||
        ProviderFile.providersOf(node).isNotEmpty) {
      return;
    }
    final groups = LogGroups.of(node);
    if (groups.isEmpty) return;
    final target = _providerFileNear(file) ?? LogMessagesInProvider.anyProvider;
    for (final group in groups) {
      final name = group.namePart.typeName;
      rule.reportAtToken(name, arguments: <Object>[name.lexeme, target]);
    }
  }

  /// The name of the only provider file of the feature of [file], its own
  /// folder or, for a widget, the folder above `widgets/`, or `null`.
  static String? _providerFileNear(File file) {
    final folder = file.parent.shortName == FeatureFolder.widgets
        ? file.parent.parent
        : file.parent;
    final providers = <String>[
      for (final child in FeatureFolder.childrenOf(folder))
        if (child is File && child.shortName.endsWith(ProviderFile.suffix))
          child.shortName,
    ];
    return providers.length == 1 ? providers.single : null;
  }
}
