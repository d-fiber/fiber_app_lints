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
import 'package:fiber_app_lints/src/analysis/provider/notify_flow.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_members.dart';
import 'package:path/path.dart' as p;

/// A warning on a `notifyListeners()` of a provider that a loop runs once
/// per item, with no `await` between two turns.
///
/// The view is built once per frame, with the last state: the notifies of
/// the first items are wasted work, one evaluation of every
/// `ProviderBuilder` per item. Notify once, after the loop. A notify
/// followed by a `return` or a `break` runs once and is not reported, nor
/// is a loop that awaits, where each turn can be shown. A call to a member
/// of the file that notifies counts as a notify.
///
/// Bad, then good:
///
/// ```dart
/// void markAll() {
///   for (final task in state.tasks) {
///     task.isDone = true;
///     notifyListeners();
///   }
/// }
///
/// void markAll() {
///   for (final task in state.tasks) {
///     task.isDone = true;
///   }
///   notifyListeners();
/// }
/// ```
final class NotifyInLoop extends AnalysisRule {
  /// The diagnostic.
  static const LintCode code = LintCode(
    'notify_in_loop',
    'This notify runs once per turn of the loop.',
    correctionMessage: 'Notify once, after the loop: the view is built once per frame.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  NotifyInLoop()
    : super(name: 'notify_in_loop', description: 'A provider notifies once after a loop, not once per turn of it.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Checks the providers of a file for [NotifyInLoop].
final class _Visitor extends SimpleAstVisitor<void> {
  final NotifyInLoop rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final path = context.currentUnit?.file.path ?? '';
    if (!p.basename(path).endsWith(ProviderFile.suffix)) return;
    for (final provider in ProviderFile.providersOf(node)) {
      NotifyFlow.of(ProviderMembers(provider: provider, unit: node)).looping.forEach(rule.reportAtNode);
    }
  }
}
