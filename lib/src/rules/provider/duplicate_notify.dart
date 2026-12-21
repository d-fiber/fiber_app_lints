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

/// A warning on a `notifyListeners()` of a provider that another notify
/// makes useless: nothing changed since the previous one, or a later one
/// always runs in the same turn.
///
/// A notify does not rebuild the screen at once: the view is built at the
/// next frame, with the state as it is then. Two notifies with no `await`
/// in between are one rebuild, and the extra one only costs an extra
/// evaluation of every `ProviderBuilder`. An `await` lets a frame pass, so
/// a notify before it, such as the one that shows a loader, is kept.
///
/// Each path of the method is read, through `if`, `switch`, `try`,
/// `return` and loops, and through the members of the file it calls: a
/// helper that always notifies counts as a notify where it is called.
///
/// Bad, then good:
///
/// ```dart
/// void _onLines(List<CartLine> lines) {
///   state.lines = lines;
///   notifyListeners();
///   notifyListeners();
/// }
///
/// void _onLines(List<CartLine> lines) {
///   state.lines = lines;
///   notifyListeners();
/// }
/// ```
///
/// A notify followed by another one on every path is reported too:
///
/// ```dart
/// void reset() {
///   state.items.clear();
///   notifyListeners(); // reported: _select always notifies after it
///   _select(null);
/// }
/// ```
final class DuplicateNotify extends AnalysisRule {
  /// The diagnostic: `{0}` says what makes the notify useless.
  static const LintCode code = LintCode(
    'duplicate_notify',
    'This notifyListeners() is useless: {0}.',
    correctionMessage: 'Remove it: the view is built once per frame, with the last state.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The reason of a notify with nothing new since the previous one.
  static const String repeated = 'nothing changed since the previous notify';

  /// The reason of a notify a later one always follows.
  static const String followed = 'another notify always follows it before the view is built';

  /// The rule, as the plugin registers it.
  DuplicateNotify()
    : super(name: 'duplicate_notify', description: 'A provider notifies once per change, not twice in the same turn.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Checks the providers of a file for [DuplicateNotify].
final class _Visitor extends SimpleAstVisitor<void> {
  final DuplicateNotify rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final path = context.currentUnit?.file.path ?? '';
    if (!p.basename(path).endsWith(ProviderFile.suffix)) return;
    for (final provider in ProviderFile.providersOf(node)) {
      final flow = NotifyFlow.of(ProviderMembers(provider: provider, unit: node));
      for (final notify in flow.repeated) {
        rule.reportAtNode(notify, arguments: const <Object>[DuplicateNotify.repeated]);
      }
      for (final notify in flow.followed) {
        rule.reportAtNode(notify, arguments: const <Object>[DuplicateNotify.followed]);
      }
    }
  }
}
