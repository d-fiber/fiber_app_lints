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
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a `for`, a `while` or a `do` in a view, or on a loop in
/// disguise: `map`, `expand`, `forEach`, `fold`, `reduce` or `where` on a
/// list, and `List.generate` or `Iterable.generate`. The view places what
/// the state gives, a list is laid out by a widget of `widgets/`.
///
/// An `if` or a `switch` that picks the widget to show stays in the view,
/// as `if (provider.state.error != null)`. Going through a list is another
/// thing: it belongs to a widget of `widgets/` that receives the list, or
/// to a `ListView.builder`, so the view stays the plan of the screen.
///
/// Bad, then good:
///
/// ```dart
/// // tasks_view.dart
/// children: [
///   for (final task in provider.state.tasks) TaskTile(task: task),
/// ],
/// children: provider.state.tasks.map(TaskTile.new).toList(),
///
/// // tasks_view.dart
/// TaskList(tasks: provider.state.visibleTasks),
///
/// // widgets/task_list.dart: lays out the tiles
/// ```
final class ViewWithoutLoops extends AnalysisRule {
  /// The diagnostic: `{0}` is the keyword.
  static const LintCode code = LintCode(
    'view_without_loops',
    "The view goes through a list with '{0}'.",
    correctionMessage:
        'Give the list to a widget of widgets/ that lays it out, or build '
        'it with ListView.builder.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ViewWithoutLoops()
    : super(
        name: 'view_without_loops',
        description:
            'A view has no for, while or do, and no map, forEach or '
            'List.generate.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    final visitor = _Visitor(rule: this, context: context);
    registry
      ..addForStatement(this, visitor)
      ..addForElement(this, visitor)
      ..addWhileStatement(this, visitor)
      ..addDoStatement(this, visitor)
      ..addMethodInvocation(this, visitor)
      ..addInstanceCreationExpression(this, visitor);
  }
}

/// Reports the loops that break [ViewWithoutLoops].
final class _Visitor extends SimpleAstVisitor<void> {
  /// The methods of a list that go through it.
  static const Set<String> _walks = <String>{
    'map',
    'expand',
    'forEach',
    'fold',
    'reduce',
    'where',
  };

  /// The classes of `dart:core` whose `generate` builds a list.
  static const Set<String> _generators = <String>{'List', 'Iterable'};
  final ViewWithoutLoops rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitForStatement(ForStatement node) =>
      _report(keyword: 'for', at: node.forKeyword.offset);

  @override
  void visitForElement(ForElement node) =>
      _report(keyword: 'for', at: node.forKeyword.offset);

  @override
  void visitWhileStatement(WhileStatement node) =>
      _report(keyword: 'while', at: node.whileKeyword.offset);

  @override
  void visitDoStatement(DoStatement node) =>
      _report(keyword: 'do', at: node.doKeyword.offset);

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName;
    final target = node.realTarget;
    if (name.name == 'generate' &&
        target is SimpleIdentifier &&
        _isGenerator(target.element)) {
      _report(
        keyword: '${target.name}.generate',
        at: target.offset,
        length: name.end - target.offset,
      );
    } else if (_walks.contains(name.name) && _isIterable(target?.staticType)) {
      _report(keyword: name.name, at: name.offset);
    }
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final constructor = node.constructorName;
    final named = constructor.name;
    final owner = constructor.type.element;
    if (named == null || named.name != 'generate' || !_isGenerator(owner)) {
      return;
    }
    _report(
      keyword: '${owner?.name}.generate',
      at: constructor.offset,
      length: constructor.length,
    );
  }

  static bool _isGenerator(Element? element) =>
      element is InterfaceElement &&
      _generators.contains(element.name) &&
      (element.library.uri.toString() == 'dart:core');

  static bool _isIterable(DartType? type) =>
      type is InterfaceType &&
      (type.isDartCoreIterable ||
          type.allSupertypes.any((supertype) => supertype.isDartCoreIterable));

  void _report({required String keyword, required int at, int? length}) {
    if (!ViewFile.isView(context.currentUnit?.file.path ?? '') &&
        !ViewFile.isView(context.definingUnit.file.path)) {
      return;
    }
    rule.reportAtOffset(
      at,
      length ?? keyword.length,
      arguments: <Object>[keyword],
    );
  }
}
