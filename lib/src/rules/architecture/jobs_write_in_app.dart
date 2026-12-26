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

import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/rules/base/file_scope.dart';
import 'package:fiber_app_lints/src/rules/base/scoped_rule.dart';
import 'package:fiber_lint/rule_kit.dart';

/// A warning on an app that changes the jobs through the static `Jobs` of
/// fiber_services: a screen and its provider only read the jobs, and a
/// service adds, cancels, retries, pauses and resumes them through its
/// `jobs`.
///
/// The service that owns a job is the one place that knows when it is
/// added and what it needs, so the app asks the service, as for any other
/// change.
///
/// Bad, then good:
///
/// ```dart
/// Future<void> retry(JobId id) => Jobs.retry(id);
///
/// Future<void> retry(JobId id) => Services.backup.backup.retryUpload(id);
/// ```
///
/// `Jobs.byId`, `Jobs.byKey`, `Jobs.attempts`, `Jobs.pending`,
/// `Jobs.running`, `Jobs.done`, `Jobs.failed`, `Jobs.cancelled`,
/// `Jobs.ofState`, `Jobs.isPaused` and `Jobs.isInitialized` are reads, and
/// are not reported. Tests are not reported either.
final class JobsWriteInApp extends ScopedRule {
  /// The members of `Jobs` that change the jobs or their queue.
  static const Set<String> writes = <String>{
    'enqueue',
    'cancel',
    'retry',
    'pause',
    'resume',
    'initialize',
    'initializeWith',
    'initializePaused',
    'dispose',
  };

  /// The diagnostic: `{0}` is the member of `Jobs`.
  static const LintCode code = LintCode(
    'jobs_write_in_app',
    "'Jobs.{0}' changes the jobs: the app only reads Jobs.",
    correctionMessage: "Call a method of the service that owns the job, which writes 'jobs.{0}' itself.",
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  JobsWriteInApp()
    : super(code: code, scope: FileScope.outsideTests, description: 'An app only reads Jobs; a service changes them.');

  @override
  void registerIn({required RuleVisitorRegistry registry, required RuleContext context}) =>
      registry.addMethodInvocation(this, _Visitor(rule: this, context: context));

  /// Whether [element] is the class `Jobs` of fiber_services.
  static bool isJobs(Element? element) =>
      element is ClassElement &&
      element.name == 'Jobs' &&
      element.library.uri.toString().startsWith('package:fiber_services/');
}

/// Reports the calls that break [JobsWriteInApp].
final class _Visitor extends RuleVisitor<JobsWriteInApp> {
  _Visitor({required super.rule, required super.context});

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    if (!JobsWriteInApp.writes.contains(name)) return;
    final element = switch (node.target) {
      SimpleIdentifier(:final element) => element,
      PrefixedIdentifier(:final identifier) => identifier.element,
      _ => null,
    };
    if (!JobsWriteInApp.isJobs(element)) return;
    rule.reportAtNode(node.methodName, arguments: <Object>[name]);
  }
}
