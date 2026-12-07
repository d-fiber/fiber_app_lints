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
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a callback of a view, such as an `onPressed` or an
/// `onChanged`, that does more than call one method of the provider.
///
/// The view stays a drawing: it places widgets and hands each gesture to
/// the provider, with the values the gesture gives and the `context` when
/// the provider navigates. Opening a screen, checking a value or choosing
/// what happens is logic, written in the provider. When something goes
/// wrong, the question is then only whether it is drawn wrong, in the
/// view, or decided wrong, in the provider.
///
/// Bad, then good:
///
/// ```dart
/// // tasks_view.dart
/// onPressed: () => context.navigator.tasks.addTask(),
///
/// // tasks_provider.dart
/// Future<void> addTask(BuildContext context) =>
///     context.navigator.tasks.addTask();
///
/// // tasks_view.dart
/// onPressed: () => provider.addTask(context),
/// ```
///
/// The values the callback gives can come from a closure around it, such
/// as the `index` of an `itemBuilder` or the context of a `Builder`:
/// `itemBuilder: (context, index) => Tile(onTap: () => provider.select(index))`.
///
/// A value written once and for all can be given too, as an enum value, a
/// literal or a `const`: `onPressed: () => provider.setFilter(Filter.done)`.
/// A value computed in the view, such as `count + 1`, is still reported.
///
/// A tear-off, such as `onPressed: provider.increment`, is left alone, and
/// so are the callbacks that return a value: `select`, `builder`, `create`.
/// A closure kept in a variable, or given through a `?:`, is a callback
/// too: `final onOpen = () => router.open();` is reported.
final class ViewCallbackCallsProvider extends AnalysisRule {
  /// The diagnostic.
  static const LintCode code = LintCode(
    'view_callback_calls_provider',
    'This callback of the view does more than call the provider.',
    correctionMessage:
        'Move what it does to a method of the provider and call only '
        'that method: () => provider.<method>(...), with the values of the '
        'callback and the context.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ViewCallbackCallsProvider()
    : super(
        name: 'view_callback_calls_provider',
        description:
            'A callback of a view only calls a method of the provider.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addFunctionExpression(
      this,
      _Visitor(rule: this, context: context),
    );
  }
}

/// Reports the callbacks that break [ViewCallbackCallsProvider].
final class _Visitor extends SimpleAstVisitor<void> {
  final ViewCallbackCallsProvider rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (node.parent is FunctionDeclaration || !_isView(context)) return;
    final expected = node.correspondingParameter?.type ?? node.staticType;
    if (expected is! FunctionType || !_isVoid(expected.returnType)) return;
    final call = _onlyCall(node.body);
    if (call != null && _callsProvider(call: call, callback: node)) return;
    rule.reportAtNode(node);
  }

  /// Whether the unit [context] visits is a view, or a part of one.
  static bool _isView(RuleContext context) =>
      ViewFile.isView(context.currentUnit?.file.path ?? '') ||
      ViewFile.isView(context.definingUnit.file.path);

  /// Whether [type] is what a callback that returns nothing returns: `void`,
  /// `Future<void>`, or `Null` for a closure with no type to follow.
  static bool _isVoid(DartType type) =>
      type is VoidType ||
      type.isDartCoreNull ||
      (type is InterfaceType &&
          (type.isDartAsyncFuture || type.isDartAsyncFutureOr) &&
          type.typeArguments.length == 1 &&
          type.typeArguments.first is VoidType);

  static MethodInvocation? _onlyCall(FunctionBody body) {
    final expression = switch (body) {
      ExpressionFunctionBody() => body.expression,
      BlockFunctionBody(:final block) when block.statements.length == 1 =>
        switch (block.statements.single) {
          ExpressionStatement(:final expression) => expression,
          ReturnStatement(:final expression) => expression,
          _ => null,
        },
      _ => null,
    };
    return switch (expression) {
      MethodInvocation() => expression,
      AwaitExpression(expression: final MethodInvocation awaited) => awaited,
      _ => null,
    };
  }

  static bool _callsProvider({
    required MethodInvocation call,
    required FunctionExpression callback,
  }) {
    final target = call.realTarget;
    final type = target?.staticType;
    if (target is! SimpleIdentifier ||
        type is! InterfaceType ||
        !ProviderFile.isProvider(type.element)) {
      return false;
    }
    final given = _givenAround(callback);
    return call.argumentList.arguments.every((argument) {
      final value = argument.argumentExpression;
      return _isConstant(value) ||
          (value is SimpleIdentifier &&
              (value.name == 'context' || given.contains(value.element)));
    });
  }

  /// Whether [value] is written once and for all, such as `Filter.done`,
  /// `'tasks'`, `3` or `const Duration(seconds: 1)`: the view names which
  /// button it is, the provider decides what that button does.
  static bool _isConstant(Expression value) => switch (value) {
    StringInterpolation() => false,
    AdjacentStrings(:final strings) => strings.every(_isConstant),
    TypedLiteral(:final constKeyword) => constKeyword != null,
    Literal() => true,
    InstanceCreationExpression() => value.isConst,
    PrefixExpression(:final operator, :final operand) =>
      operator.lexeme == '-' && _isConstant(operand),
    Identifier() => _isConstantElement(value.element),
    PropertyAccess(:final propertyName) => _isConstantElement(
      propertyName.element,
    ),
    _ => false,
  };

  /// Whether [element] reads a `const`, an enum value included.
  static bool _isConstantElement(Element? element) => switch (element) {
    PropertyAccessorElement(:final variable) => variable.isConst,
    VariableElement(:final isConst) => isConst,
    _ => false,
  };

  /// The parameters of [callback] and of the closures and the method around
  /// it, such as the `index` of an `itemBuilder` that holds the callback.
  static Set<Element> _givenAround(FunctionExpression callback) {
    final given = <Element>{};
    for (AstNode? node = callback; node != null; node = node.parent) {
      final parameters = switch (node) {
        FunctionExpression(:final parameters) => parameters,
        MethodDeclaration(:final parameters) => parameters,
        _ => null,
      };
      for (final parameter
          in parameters?.parameters ?? const <FormalParameter>[]) {
        final element = parameter.declaredFragment?.element;
        if (element != null) {
          given.add(element);
        }
      }
    }
    return given;
  }
}
