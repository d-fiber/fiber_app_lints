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

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:fiber_app_lints/src/analysis/ast/this_prefix.dart';

/// A setter of a `ChangeNotifier` that assigns its parameter and calls
/// `notifyListeners()` without first checking that the value changed.
///
/// `unguarded_notify` reports [notify], and `AddEqualityGuard` inserts
/// `if (fieldSource == parameterName) return;` at the start of [body].
final class UnguardedSetter {
  /// The body of the setter.
  final BlockFunctionBody body;

  /// The `notifyListeners()` call.
  final MethodInvocation notify;

  /// The source of the assigned field, as written (`_title`,
  /// `this._title`).
  final String fieldSource;

  /// The name of the setter parameter (`value`).
  final String parameterName;

  const UnguardedSetter._({
    required this.body,
    required this.notify,
    required this.fieldSource,
    required this.parameterName,
  });

  /// The setter [node] as an unguarded setter, or null when it is not one.
  ///
  /// [node] is one when a setter of a `ChangeNotifier` assigns its parameter
  /// with `=`, then calls `notifyListeners()`, and no condition compares the
  /// parameter with the field (`if (_x == value) return;`,
  /// `if (!listEquals(_x, value))`). `_x += value` always changes the field,
  /// so it is never reported.
  static UnguardedSetter? of(MethodDeclaration node) {
    if (!node.isSetter || node.isStatic) return null;
    final owner = node.declaredFragment?.element.enclosingElement;
    if (owner is! InterfaceElement || !_isChangeNotifier(owner)) return null;
    final body = node.body;
    if (body is! BlockFunctionBody) return null;
    final parameter =
        node.parameters?.parameters.firstOrNull?.declaredFragment?.element;
    if (parameter == null) return null;

    final finder = _SetterBodyFinder(parameter);
    body.block.accept(finder);
    final assignment = finder.assignment;
    final notify = finder.notify;
    if (assignment == null || notify == null) return null;
    if (notify.offset < assignment.offset) return null;

    final fieldSource = assignment.leftHandSide.toSource();
    final bareField = withoutThisPrefix(fieldSource);
    final names = {
      bareField,
      'this.$bareField',
      node.name.lexeme,
      'this.${node.name.lexeme}',
    };
    final isGuarded = finder.conditions.any(
      (condition) =>
          condition.offset < notify.offset &&
          _comparisons(condition).any(
            (comparison) =>
                _mentionsElement(node: comparison, element: parameter) &&
                _mentionsSource(node: comparison, sources: names),
          ),
    );
    if (isGuarded) return null;
    return UnguardedSetter._(
      body: body,
      notify: notify,
      fieldSource: fieldSource,
      parameterName: parameter.name ?? 'value',
    );
  }
}

/// Whether `element` extends or mixes in `ChangeNotifier`.
/// The comparisons of [condition] that can tell the new value from the old
/// one: `==`, `!=` and `identical(...)`, wherever they sit in it.
List<Expression> _comparisons(Expression condition) {
  final finder = _ComparisonFinder();
  condition.accept(finder);
  return finder.comparisons;
}

/// Collects the `==`, `!=` and `identical(...)` of a condition.
final class _ComparisonFinder extends RecursiveAstVisitor<void> {
  final List<Expression> comparisons = [];

  @override
  void visitBinaryExpression(BinaryExpression node) {
    final operator = node.operator.type;
    if (operator == TokenType.EQ_EQ || operator == TokenType.BANG_EQ) {
      comparisons.add(node);
    }
    super.visitBinaryExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == 'identical' && node.target == null) {
      comparisons.add(node);
    }
    super.visitMethodInvocation(node);
  }
}

bool _isChangeNotifier(InterfaceElement element) => element.allSupertypes.any(
  (supertype) => supertype.element.name == 'ChangeNotifier',
);

/// Whether [node] contains an identifier that refers to [element].
bool _mentionsElement({required AstNode node, required Element element}) {
  final finder = _ElementFinder(element);
  node.accept(finder);
  return finder.isFound;
}

/// Whether [node] contains an expression whose source is one of [sources].
bool _mentionsSource({required AstNode node, required Set<String> sources}) {
  final finder = _SourceFinder(sources);
  node.accept(finder);
  return finder.isFound;
}

/// Finds, in a setter body, the first assignment of the parameter, the
/// first `notifyListeners()` and every condition.
final class _SetterBodyFinder extends RecursiveAstVisitor<void> {
  /// The setter parameter.
  final Element parameter;

  /// The first plain assignment of [parameter], if any.
  AssignmentExpression? assignment;

  /// The first `notifyListeners()` call, if any.
  MethodInvocation? notify;

  /// The conditions of every `if` and conditional expression.
  final List<Expression> conditions = [];

  /// A finder of the assignment of [parameter].
  _SetterBodyFinder(this.parameter);

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final value = node.rightHandSide;
    if (node.operator.lexeme == '=' &&
        value is SimpleIdentifier &&
        value.element == parameter) {
      assignment ??= node;
    }
    super.visitAssignmentExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.target;
    if (node.methodName.name == 'notifyListeners' &&
        (target == null || target is ThisExpression)) {
      notify ??= node;
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitIfStatement(IfStatement node) {
    conditions.add(node.expression);
    super.visitIfStatement(node);
  }

  @override
  void visitConditionalExpression(ConditionalExpression node) {
    conditions.add(node.condition);
    super.visitConditionalExpression(node);
  }
}

/// Finds an identifier that refers to [element].
final class _ElementFinder extends RecursiveAstVisitor<void> {
  /// The element searched for.
  final Element element;

  /// Whether an identifier referring to [element] was visited.
  bool isFound = false;

  /// A finder of [element].
  _ElementFinder(this.element);

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.element == element) isFound = true;
  }
}

/// Finds an expression whose source is one of `sources`.
///
/// Identifiers and `this.name` are matched by name, which avoids printing
/// the source of every node.
final class _SourceFinder extends GeneralizingAstVisitor<void> {
  /// Matches a whole Dart identifier.
  static final RegExp _identifier = RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$');

  /// The sources that are a simple identifier.
  final Set<String> _names = {};

  /// The names `x` of the sources written `this.x`.
  final Set<String> _thisNames = {};

  /// The sources of any other form.
  final Set<String> _otherSources = {};

  /// Whether an expression with one of the sources was visited.
  bool isFound = false;

  /// A finder of [sources].
  _SourceFinder(Set<String> sources) {
    for (final source in sources) {
      final bareSource = withoutThisPrefix(source);
      if (_identifier.hasMatch(source)) {
        _names.add(source);
      } else if (bareSource != source && _identifier.hasMatch(bareSource)) {
        _thisNames.add(bareSource);
      } else {
        _otherSources.add(source);
      }
    }
  }

  @override
  void visitNode(AstNode node) {
    if (isFound) return;
    super.visitNode(node);
  }

  @override
  void visitExpression(Expression node) {
    if (isFound) return;
    if (_matches(node)) {
      isFound = true;
      return;
    }
    super.visitExpression(node);
  }

  /// Whether the source of [node] is one of the sources searched for.
  bool _matches(Expression node) {
    if (node is SimpleIdentifier) return _names.contains(node.name);
    if (node is PropertyAccess &&
        node.target is ThisExpression &&
        node.operator.type == TokenType.PERIOD) {
      if (_thisNames.contains(node.propertyName.name)) return true;
    }
    if (_otherSources.isEmpty) return false;
    return _otherSources.contains(node.toSource());
  }
}
