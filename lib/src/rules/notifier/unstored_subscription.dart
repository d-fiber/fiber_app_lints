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
import 'package:fiber_app_lints/src/analysis/notifier/unstored_listen.dart';

/// A warning on a stream subscription that a `ProviderNotifier` starts and
/// never cancels.
///
/// The notifier keeps listening, and stays in memory, after its page is
/// closed.
///
/// Bad:
///
/// ```dart
/// ProviderServer() : super(ServerState()) {
///   status.listen(_onStatus);
/// }
/// ```
///
/// Good, as the quick fix writes it: `.store(this)` cancels the subscription
/// when the notifier is disposed.
///
/// ```dart
/// ProviderServer() : super(ServerState()) {
///   status.listen(_onStatus).store(this);
/// }
/// ```
///
/// Keeping the subscription in a field to cancel it yourself is fine too.
final class UnstoredSubscription extends AnalysisRule {
  /// The diagnostic, reported on the `listen` name.
  static const LintCode code = LintCode(
    'unstored_subscription',
    'This stream subscription is never cancelled: the notifier keeps '
        'listening (and leaks) after its page is closed.',
    correctionMessage:
        "Add '.store(this)' to cancel it when the notifier is disposed.",
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UnstoredSubscription()
    : super(
        name: 'unstored_subscription',
        description:
            'Stream subscriptions of a ProviderNotifier should be stored to be '
            'cancelled on dispose.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

/// Reports the nodes that break [UnstoredSubscription].
final class _Visitor extends SimpleAstVisitor<void> {
  final UnstoredSubscription rule;

  _Visitor(this.rule);

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (UnstoredListen.of(node) != null) rule.reportAtNode(node.methodName);
  }
}
