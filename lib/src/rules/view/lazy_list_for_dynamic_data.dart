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
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/types/type_predicates.dart';
import 'package:fiber_app_lints/src/rules/base/file_scope.dart';
import 'package:fiber_app_lints/src/rules/base/scoped_rule.dart';
import 'package:fiber_lint/rule_kit.dart';

/// A warning on a list of data built all at once: the `children` of a
/// `ListView` or a `Column` made from a collection whose size the code does
/// not fix, with `.map` or a `for`.
///
/// Every row is then built, laid out and kept, those far below the screen
/// included, and the whole list again at each change. `ListView.builder`
/// builds the rows that are seen, as the list scrolls:
///
/// ```dart
/// ListView(children: tasks.map((task) => TaskTile(task: task)).toList())
///
/// ListView.builder(
///   itemCount: tasks.length,
///   itemBuilder: (context, index) => TaskTile(task: tasks[index]),
/// )
/// ```
///
/// A `ListView` is reported wherever it is. A `Column` is reported when it
/// is the list itself: what `build` or a builder returns, or the child of a
/// `SingleChildScrollView`. A `Column` inside a card, a section or a
/// dialog lays out a few parts of a screen, and stays.
///
/// A list whose size is written in the code is not reported: the values of
/// an enum (`Mode.values`), a list literal, a constant, or a collection cut
/// with `take` by a number or a constant. A `Row`, which holds what fits on
/// one line, is not reported either.
final class LazyListForDynamicData extends ScopedRule {
  /// The widgets of Flutter whose `children` are built at once.
  static const Set<String> widgets = <String>{'ListView', 'Column'};

  /// The diagnostic: `{0}` is the widget, `{1}` the collection.
  static const LintCode code = LintCode(
    'lazy_list_for_dynamic_data',
    "'{0}' builds a row for each element of '{1}' at once.",
    correctionMessage: 'Use ListView.builder, which builds the rows as they are seen.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  LazyListForDynamicData()
    : super(
        code: code,
        scope: FileScope.outsideTests,
        description: 'A list of data whose size varies is built as it scrolls, with ListView.builder.',
      );

  @override
  void registerIn({required RuleVisitorRegistry registry, required RuleContext context}) =>
      registry.addInstanceCreationExpression(this, _Visitor(rule: this, context: context));

  /// Whether [column] is a list on its own: returned by a `build` method
  /// or by a builder, or the child of a `SingleChildScrollView`.
  static bool isList(Expression column) {
    var expression = column;
    while (true) {
      final parent = expression.parent;
      if (parent is ParenthesizedExpression ||
          (parent is ConditionalExpression && parent.condition != expression) ||
          (parent is SwitchExpressionCase && parent.expression == expression)) {
        expression = parent is SwitchExpressionCase ? parent.parent! as Expression : parent! as Expression;
        continue;
      }
      if (parent is NamedArgument) {
        final owner = parent.parent?.parent;
        return parent.name.lexeme == 'child' &&
            owner is InstanceCreationExpression &&
            owner.constructorName.type.name.lexeme == 'SingleChildScrollView';
      }
      final body = parent is ExpressionFunctionBody ? parent : parent?.thisOrAncestorOfType<FunctionBody>();
      if (parent is! ExpressionFunctionBody && parent is! ReturnStatement) return false;
      final function = body?.parent;
      if (function is MethodDeclaration) return function.name.lexeme == 'build';
      final argument = function?.parent;
      return function is FunctionExpression &&
          argument is NamedArgument &&
          argument.name.lexeme.toLowerCase().endsWith('builder');
    }
  }

  /// The collection [children] builds its widgets from, when its size is
  /// not written in the code, or `null`.
  static Expression? dynamicSourceOf(Expression children) {
    if (children is ListLiteral) {
      for (final element in children.elements) {
        final source = switch (element) {
          SpreadElement(:final expression) => _mapped(expression),
          ForElement(:final forLoopParts) => forLoopParts is ForEachParts ? forLoopParts.iterable : null,
          _ => null,
        };
        if (source != null && isDynamic(source)) return source;
      }
      return null;
    }
    final source = _mapped(children);
    return source != null && isDynamic(source) ? source : null;
  }

  /// The collection of `source.map(...)`, with or without `.toList()`, or
  /// `null`.
  static Expression? _mapped(Expression expression) {
    var call = expression;
    if (call is MethodInvocation && call.methodName.name == 'toList') {
      final target = call.target;
      if (target == null) return null;
      call = target;
    }
    if (call is MethodInvocation && call.methodName.name == 'map') return call.target;
    return null;
  }

  /// Whether the size of [source] is not written in the code.
  static bool isDynamic(Expression source) {
    final expression = source.unParenthesized;
    if (!isCollectionType(expression.staticType)) return false;
    if (expression is TypedLiteral) return false;
    if (expression is MethodInvocation) {
      final name = expression.methodName.name;
      if (name == 'take' && _isFixedNumber(expression.argumentList.arguments.firstOrNull)) return false;
      final target = expression.target;
      if (target != null && _isPassing(name)) return isDynamic(target);
      return true;
    }
    final element = switch (expression) {
      Identifier(:final element) => element,
      PropertyAccess(:final propertyName) => propertyName.element,
      _ => null,
    };
    if (element is GetterElement) {
      if (element.name == 'values' && element.enclosingElement is EnumElement) return false;
      final variable = element.variable;
      if (variable.isConst || (variable.isFinal && _isFixedAtStart(variable))) return false;
    }
    if (element is VariableElement && element.isConst) return false;
    return true;
  }

  /// Whether [name] gives a collection no longer than its target.
  static bool _isPassing(String name) => const <String>{'where', 'whereType', 'toList', 'toSet', 'skip'}.contains(name);

  static bool _isFixedNumber(Argument? argument) {
    if (argument is IntegerLiteral) return true;
    final element = switch (argument) {
      Identifier(:final element) => element,
      _ => null,
    };
    return (element is GetterElement && element.variable.isConst) || (element is VariableElement && element.isConst);
  }

  /// Whether [variable] is a top-level or static `final` variable, set once,
  /// such as `static final List<Mode> modes = [Mode.a, Mode.b];`.
  static bool _isFixedAtStart(PropertyInducingElement variable) =>
      (variable.isStatic || variable.enclosingElement is LibraryElement) && variable.hasInitializer && variable.isFinal;
}

/// Reports the lists that break [LazyListForDynamicData].
final class _Visitor extends RuleVisitor<LazyListForDynamicData> {
  _Visitor({required super.rule, required super.context});

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final type = node.constructorName.type.element;
    if (type == null ||
        !LazyListForDynamicData.widgets.any((name) => FlutterElement.isFlutterClass(element: type, name: name)) ||
        node.constructorName.name != null ||
        (type.name == 'Column' && !LazyListForDynamicData.isList(node))) {
      return;
    }
    for (final argument in node.argumentList.arguments) {
      if (argument is! NamedArgument || argument.name.lexeme != 'children') continue;
      final source = LazyListForDynamicData.dynamicSourceOf(argument.argumentExpression);
      if (source != null) {
        rule.reportAtToken(argument.name, arguments: <Object>[type.name ?? '', source.toSource()]);
      }
    }
  }
}
