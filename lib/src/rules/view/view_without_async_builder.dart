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
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a `FutureBuilder` or a `StreamBuilder` in a view or one of
/// its widgets, written as it is, through a `typedef` or through a subclass:
/// what is asynchronous happens in the provider and reaches the screen
/// through the state.
///
/// The provider then decides what the screen shows while it waits, when it
/// fails and once it has the value, and its tests check each case without
/// a widget.
///
/// Bad, then good:
///
/// ```dart
/// // tasks_view.dart
/// StreamBuilder<List<Task>>(
///   stream: Services.tasks.task.tasks.stream,
///   builder: ...,
/// ),
///
/// // tasks_provider.dart: follows the stream and fills state._tasks
/// // tasks_view.dart
/// ProviderBuilder<TasksProvider>(
///   select: (provider) => provider.state.visibleTasks,
///   builder: (provider) {
///     return TaskList(tasks: provider.state.visibleTasks);
///   },
/// ),
/// ```
final class ViewWithoutAsyncBuilder extends AnalysisRule {
  /// The diagnostic: `{0}` is the builder.
  static const LintCode code = LintCode(
    'view_without_async_builder',
    'The screen waits in a {0}.',
    correctionMessage:
        'Follow the future or the stream in the provider, keep what it '
        'gives in the state, and read it with a ProviderBuilder.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ViewWithoutAsyncBuilder()
    : super(
        name: 'view_without_async_builder',
        description:
            'A view and its widgets have no FutureBuilder or StreamBuilder.',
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
      ..addInstanceCreationExpression(this, visitor)
      ..addConstructorReference(this, visitor);
  }
}

/// Reports the builders that break [ViewWithoutAsyncBuilder].
final class _Visitor extends SimpleAstVisitor<void> {
  final ViewWithoutAsyncBuilder rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) =>
      _check(type: node.constructorName.type, created: node.staticType);

  @override
  void visitConstructorReference(ConstructorReference node) {
    final created = node.staticType;
    _check(
      type: node.constructorName.type,
      created: created is FunctionType ? created.returnType : null,
    );
  }

  /// Reports [type] when it creates a [created] that is, or extends, a
  /// builder of Flutter, written as it is, through a `typedef` or a
  /// subclass.
  void _check({required NamedType type, required DartType? created}) {
    if (created is! InterfaceType ||
        (!ViewFile.isViewOrWidget(context.currentUnit?.file.path ?? '') &&
            !ViewFile.isViewOrWidget(context.definingUnit.file.path))) {
      return;
    }
    final builder = <InterfaceType>[created, ...created.allSupertypes]
        .map((candidate) => candidate.element)
        .where(
          (element) =>
              FlutterElement.isFlutterClass(
                element: element,
                name: 'FutureBuilder',
              ) ||
              FlutterElement.isFlutterClass(
                element: element,
                name: 'StreamBuilder',
              ),
        )
        .firstOrNull;
    if (builder == null) return;
    rule.reportAtNode(type, arguments: <Object>[builder.name ?? '']);
  }
}
