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
import 'package:fiber_app_lints/src/analysis/provider/listener_loops.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_members.dart';
import 'package:path/path.dart' as p;

/// A warning on a listener of a provider that its own writes call again.
///
/// A listener added with `listen`, `addListener` or `listenTo` runs each
/// time its source changes. When it writes that source on every call, or
/// when two listeners always write each other's source, each call starts
/// the next one: an endless loop, or a cascade that only stops when the
/// value stops changing. A listener of the provider itself that notifies
/// calls itself until the stack overflows.
///
/// A write behind a condition, such as `if (text != trimmed)`, is the way
/// to end a cascade and is not reported. What a method of a service writes
/// inside the service is not seen.
///
/// Bad, then good:
///
/// ```dart
/// MarksProvider() : super(MarksState()) {
///   _marks.stream.listen((marks) => _marks.value = marks.toSet().toList()).store(this);
/// }
///
/// MarksProvider() : super(MarksState()) {
///   _marks.stream.listen(_onMarks).store(this);
/// }
///
/// void _onMarks(List<Mark> marks) {
///   state.marks = marks.toSet().toList();
///   notifyListeners();
/// }
/// ```
final class ListenerFeedbackLoop extends AnalysisRule {
  /// The diagnostic: `{0}` is the loop.
  static const LintCode code = LintCode(
    'listener_feedback_loop',
    'This listener calls itself again: {0}.',
    correctionMessage: 'Write the state, not the source the listener listens to, or check the value first.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ListenerFeedbackLoop()
    : super(
        name: 'listener_feedback_loop',
        description: 'A listener of a provider does not write the source it listens to.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }

  /// The words of the loop of [sources], the first one being the source
  /// the listener writes.
  static String describe(List<String> sources) {
    if (sources.length == 1) {
      final source = sources.first;
      return source == ListenerLoops.self
          ? 'it notifies the provider it listens to'
          : "it writes '$source', the source it listens to";
    }
    final steps = <String>[for (final source in sources.skip(1)) "'$source'"];
    return "it writes ${steps.join(', whose listener writes ')}, whose listener writes '${sources.first}' back";
  }
}

/// Checks the providers of a file for [ListenerFeedbackLoop].
final class _Visitor extends SimpleAstVisitor<void> {
  final ListenerFeedbackLoop rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final path = context.currentUnit?.file.path ?? '';
    if (!p.basename(path).endsWith(ProviderFile.suffix)) return;
    for (final provider in ProviderFile.providersOf(node)) {
      for (final loop in ListenerLoops.of(ProviderMembers(provider: provider, unit: node))) {
        rule.reportAtNode(loop.registration, arguments: <Object>[ListenerFeedbackLoop.describe(loop.sources)]);
      }
    }
  }
}
