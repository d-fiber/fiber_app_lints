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
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a view, or a widget, that computes a value from the state
/// of a provider: a comparison, a `!`, an operator, a `${}` or a call that
/// takes a value of the state.
///
/// The computation is a getter of `<State>Extension`, at the bottom of the
/// file of the provider, and the view reads `provider.state.<getter>` as it reads
/// a variable. The view then only places what the state gives, and the
/// computation is tested with the provider, without a widget.
///
/// Bad, then good:
///
/// ```dart
/// // add_task_view.dart
/// errorText: provider.state.error == AddTaskError.invalidCost
///     ? S.add.invalidCost
///     : null,
///
/// // add_task_provider.dart
/// extension AddTaskStateExtension on AddTaskState {
///   String? get costError =>
///       error == AddTaskError.invalidCost ? S.add.invalidCost : null;
/// }
///
/// // add_task_view.dart
/// errorText: provider.state.costError,
/// ```
///
/// A variable that holds the state, such as `final state = provider.state;`
/// or a widget given the whole state, is read as the state.
///
/// Choosing what to show stays in the view: a `?:`, an `if` or a `switch`
/// on a value of the state, a test against `null`, such as
/// `if (provider.state.error != null) Text(provider.state.error!)`, the
/// negation of a flag, such as `!provider.state.isLoading`, and a fallback
/// written once and for all, such as `provider.state.error ?? ''`, are not
/// computations. A comparison inside the condition still is, and so is a
/// member of a value of the state, such as `!provider.state.title.isEmpty`.
///
/// A value of the state given as it is to a widget, such as
/// `Text(provider.state.title)`, is not reported, and neither is a call of the
/// provider, such as `provider.setTitle(title)`, nor a call of a method of
/// the file of the provider, such as `provider.state.lineAt(index)`.
final class StateComputedInView extends AnalysisRule {
  /// The diagnostic: `{0}` is the extension the computation belongs to.
  static const LintCode code = LintCode(
    'state_computed_in_view',
    'The view computes a value from the state.',
    correctionMessage:
        'Add a getter to {0}, at the bottom of the file of the provider, '
        'and read it with provider.state.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  StateComputedInView()
    : super(
        name: 'state_computed_in_view',
        description:
            'A view reads the values of a state, and the state computes '
            'them in its extension.',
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
      ..addBinaryExpression(this, visitor)
      ..addPrefixExpression(this, visitor)
      ..addIsExpression(this, visitor)
      ..addStringInterpolation(this, visitor)
      ..addMethodInvocation(this, visitor)
      ..addFunctionExpressionInvocation(this, visitor);
  }
}

/// Reports the computations that break [StateComputedInView].
final class _Visitor extends SimpleAstVisitor<void> {
  final StateComputedInView rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitBinaryExpression(BinaryExpression node) {
    if (_isChoice(node)) return;
    _check(node);
  }

  @override
  void visitPrefixExpression(PrefixExpression node) {
    if (_isChoice(node)) return;
    _check(node);
  }

  @override
  void visitIsExpression(IsExpression node) => _check(node);

  @override
  void visitStringInterpolation(StringInterpolation node) => _check(node);

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (_isPlaced(node)) return;
    _check(node);
  }

  @override
  void visitFunctionExpressionInvocation(FunctionExpressionInvocation node) =>
      _check(node);

  void _check(Expression node) {
    final path = context.currentUnit?.file.path ?? '';
    if (path.endsWith('.g.dart') ||
        path.endsWith(ProviderFile.suffix) ||
        (!ViewFile.isViewOrWidget(path) &&
            !ViewFile.isViewOrWidget(context.definingUnit.file.path))) {
      return;
    }
    final state = _StateRead.firstIn(node);
    if (state == null || _insideReported(node)) return;
    rule.reportAtNode(node, arguments: <Object>['${state}Extension']);
  }

  /// Whether a computation around [node] is reported already.
  static bool _insideReported(Expression node) {
    var parent = node.parent;
    while (parent != null && parent is! Statement && parent is! FunctionBody) {
      if (_isComputation(parent) && _StateRead.firstIn(parent) != null) {
        return true;
      }
      parent = parent.parent;
    }
    return false;
  }

  /// Whether [node] only tests whether a value is there, as
  /// `provider.state.error != null`: the view picks what to show with it.
  static bool _isNullTest(BinaryExpression node) =>
      (node.operator.type == TokenType.EQ_EQ ||
          node.operator.type == TokenType.BANG_EQ) &&
      (node.leftOperand is NullLiteral || node.rightOperand is NullLiteral);

  /// Whether [node] picks what to show rather than computing a value: a
  /// test against `null`, the negation of a flag of the state, as
  /// `!provider.state.isLoading`, or a value of the state with a fallback
  /// written once and for all, as `provider.state.error ?? ''` or
  /// `provider.state.title ?? S.tasks.untitled`.
  static bool _isChoice(Expression node) => switch (node) {
    BinaryExpression() => _isNullTest(node) || _isFallback(node),
    PrefixExpression(:final operator, :final operand) =>
      operator.type == TokenType.BANG &&
          _isValueOfState(operand.unParenthesized),
    _ => false,
  };

  static bool _isFallback(BinaryExpression node) =>
      node.operator.type == TokenType.QUESTION_QUESTION &&
      _isValueOfState(node.leftOperand.unParenthesized) &&
      _isWrittenOnce(node.rightOperand.unParenthesized);

  /// Whether [node] reads one value of a state as it is, such as
  /// `provider.state.isLoading` or a getter of its extension, and not a
  /// member of that value, such as `provider.state.title.isEmpty`.
  static bool _isValueOfState(Expression node) {
    final target = switch (node) {
      PropertyAccess(:final realTarget) => realTarget.staticType,
      PrefixedIdentifier(:final prefix) => prefix.staticType,
      _ => null,
    };
    return target is InterfaceType && _StateRead._isState(target.element);
  }

  /// Whether [value] is written once and for all: a literal, a `const`, an
  /// enum value, or a text of the generated class `S`.
  static bool _isWrittenOnce(Expression value) => switch (value) {
    StringInterpolation() => false,
    AdjacentStrings(:final strings) => strings.every(_isWrittenOnce),
    TypedLiteral(:final constKeyword) => constKeyword != null,
    Literal() => true,
    InstanceCreationExpression() => value.isConst,
    PrefixExpression(:final operator, :final operand) =>
      operator.type == TokenType.MINUS && _isWrittenOnce(operand),
    Identifier() => _isConstant(value.element) || _isText(value),
    PropertyAccess(:final propertyName) =>
      _isConstant(propertyName.element) || _isText(value),
    _ => false,
  };

  static bool _isConstant(Element? element) => switch (element) {
    PropertyAccessorElement(:final variable) => variable.isConst,
    VariableElement(:final isConst) => isConst,
    _ => false,
  };

  /// Whether [value] reads a text of `S`, the class `fiber strings` writes
  /// in `lib/gen/strings.g.dart`, such as `S.tasks.untitled`.
  static bool _isText(Expression value) {
    var root = value;
    while (true) {
      if (root is PropertyAccess) {
        root = root.realTarget;
      } else if (root is PrefixedIdentifier) {
        root = root.prefix;
      } else {
        break;
      }
    }
    final element = root is SimpleIdentifier ? root.element : null;
    return element is InterfaceElement &&
        element.name == 'S' &&
        element.library.uri.path.endsWith('strings.g.dart');
  }

  static bool _isComputation(AstNode node) =>
      (node is BinaryExpression && !_isChoice(node)) ||
      (node is PrefixExpression && !_isChoice(node)) ||
      node is IsExpression ||
      node is StringInterpolation ||
      node is FunctionExpressionInvocation ||
      (node is MethodInvocation && !_isPlaced(node));

  /// Whether [node] calls a method the provider already gives: a method of
  /// the provider, of one of its mixins, or one declared in the file of a
  /// provider, such as a method of `<State>Extension`.
  static bool _isPlaced(MethodInvocation node) {
    final element = node.methodName.element;
    final owner = element?.enclosingElement;
    if (owner != null && ProviderFile.isProvider(owner)) return true;
    final target = node.realTarget?.staticType;
    if (target is InterfaceType && ProviderFile.isProvider(target.element)) {
      return true;
    }
    final library = element?.library?.uri.path ?? '';
    return library.endsWith(ProviderFile.suffix);
  }
}

/// Finds a read of a state inside a node: `provider.state`, or a variable
/// that holds a state.
final class _StateRead extends RecursiveAstVisitor<void> {
  /// Whether each class is a state, kept: a view reads the values of a few
  /// states many times.
  static final Expando<bool> _states = Expando<bool>();
  String? state;

  /// The name of the state the first read of [node] reads, or `null`.
  static String? firstIn(AstNode node) {
    final finder = _StateRead();
    node.accept(finder);
    return finder.state;
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    _read(name: node.propertyName, target: node.realTarget.staticType);
    super.visitPropertyAccess(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    _read(name: node.identifier, target: node.prefix.staticType);
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final type = node.staticType;
    if (state == null && type is InterfaceType && _isState(type.element)) {
      state = type.element.name;
    }
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  /// Whether [element] is the state of a provider of its library, such as
  /// a variable `state` that holds `provider.state`, or a widget given the
  /// whole state.
  static bool _isState(InterfaceElement element) {
    if (ProviderFile.isFramework(element)) return false;
    return _states[element] ??= _declaresState(element);
  }

  static bool _declaresState(InterfaceElement element) =>
      element.library.classes.any(
        (candidate) =>
            ProviderFile.isProvider(candidate) &&
            candidate.allSupertypes.any(
              (type) =>
                  type.element.name == 'ProviderNotifier' &&
                  ProviderFile.isFramework(type.element) &&
                  type.typeArguments.isNotEmpty &&
                  type.typeArguments.first.element == element,
            ),
      );

  void _read({required SimpleIdentifier name, required DartType? target}) {
    if (state != null ||
        name.name != 'state' ||
        target is! InterfaceType ||
        !ProviderFile.isProvider(target.element)) {
      return;
    }
    state = name.staticType?.element?.name;
  }
}
