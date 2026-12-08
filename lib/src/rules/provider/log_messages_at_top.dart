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
import 'package:fiber_app_lints/src/analysis/provider/log_groups.dart';

/// A warning on a group of log messages, a class annotated with
/// `@LogMessages`, in the file of a provider, that is declared below the
/// state or the provider, or after another group.
///
/// A provider has one group, declared above its state: the file reads top
/// to bottom as the messages it writes, the state, then the provider. The
/// types the group uses, such as an enum given as a reason, may come
/// before it. A provider whose state is declared elsewhere keeps its group
/// above the provider.
///
/// Bad, then good:
///
/// ```dart
/// // settings/settings_provider.dart
/// final class SettingsState { ... }
///
/// @LogMessages(tag: 'settings')
/// abstract final class SettingsLogs { ... }
///
/// // settings/settings_provider.dart
/// @LogMessages(tag: 'settings')
/// abstract final class SettingsLogs { ... }
///
/// final class SettingsState { ... }
/// ```
///
/// A quick fix moves a group declared too low above the state. A second
/// group is not moved: its messages go into the first one.
final class LogMessagesAtTop extends AnalysisRule {
  /// The diagnostic: `{0}` is the group, `{1}` the class it is declared
  /// below, `{2}` what to do.
  static const LintCode code = LintCode(
    'log_messages_at_top',
    "'{0}' is declared below '{1}'.",
    correctionMessage:
        'Declare one group of log messages per provider, above its state: '
        '{2}.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  LogMessagesAtTop()
    : super(
        name: 'log_messages_at_top',
        description:
            'A provider declares one group of log messages, above its state.',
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

/// Reports the groups that break [LogMessagesAtTop].
final class _Visitor extends SimpleAstVisitor<void> {
  final LogMessagesAtTop rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    final anchor = LogGroups.anchorOf(node);
    if (file == null || file.path.endsWith('.g.dart') || anchor == null) {
      return;
    }
    final groups = LogGroups.of(node);
    final first = groups.firstOrNull;
    if (first == null) return;
    final anchorName = anchor.namePart.typeName.lexeme;
    final firstName = first.namePart.typeName.lexeme;
    if (LogGroups.misplacedIn(node) == first) {
      rule.reportAtToken(
        first.namePart.typeName,
        arguments: <Object>[
          firstName,
          anchorName,
          "move '$firstName' above '$anchorName'",
        ],
      );
    }
    for (final group in groups.skip(1)) {
      final name = group.namePart.typeName;
      rule.reportAtToken(
        name,
        arguments: <Object>[
          name.lexeme,
          firstName,
          "move the messages of '${name.lexeme}' into '$firstName'",
        ],
      );
    }
  }
}
