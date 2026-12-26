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
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';

/// The conditions that read whether a provider is disposed: `isDisposed`,
/// its negation, a comparison of it, or a member of the provider that
/// gives `true` once it is disposed.
///
/// ```dart
/// DisposedCondition.meansDisposed(condition); // if (isDisposed || _isStale(id))
/// DisposedCondition.isEarlyExit(statement); // if (isDisposed) return;
/// ```
abstract final class DisposedCondition {
  /// Whether [expression] is true when the provider is disposed: `isDisposed`,
  /// `isDisposed == true`, or one side of `||` that is.
  static bool meansDisposed(Expression expression) => _meansDisposed(expression: expression, depth: 0);

  /// [meansDisposed], [depth] members deep.
  static bool _meansDisposed({required Expression expression, required int depth}) {
    final inner = expression.unParenthesized;
    if (isDisposed(inner) || _isDisposedCheck(expression: inner, depth: depth)) return true;
    if (inner is! BinaryExpression) return false;
    return switch (inner.operator.type) {
      TokenType.BAR_BAR =>
        _meansDisposed(expression: inner.leftOperand, depth: depth) ||
            _meansDisposed(expression: inner.rightOperand, depth: depth),
      TokenType.EQ_EQ => _compares(node: inner, isTrue: true),
      _ => false,
    };
  }

  /// Whether [expression] is true only while the provider is alive:
  /// `!isDisposed`, `isDisposed == false`, or one side of `&&` that is.
  static bool meansAlive(Expression expression) {
    final inner = expression.unParenthesized;
    if (inner is PrefixExpression && inner.operator.type == TokenType.BANG) {
      return isDisposed(inner.operand.unParenthesized);
    }
    if (inner is! BinaryExpression) return false;
    return switch (inner.operator.type) {
      TokenType.AMPERSAND_AMPERSAND => meansAlive(inner.leftOperand) || meansAlive(inner.rightOperand),
      TokenType.EQ_EQ => _compares(node: inner, isTrue: false),
      _ => false,
    };
  }

  static bool _compares({required BinaryExpression node, required bool isTrue}) {
    final left = node.leftOperand.unParenthesized;
    final right = node.rightOperand.unParenthesized;
    bool isValue(Expression side) => side is BooleanLiteral && side.value == isTrue;
    return (isDisposed(left) && isValue(right)) || (isDisposed(right) && isValue(left));
  }

  /// Whether [expression] calls a method, or reads a getter, of the same
  /// class that gives `true` when the provider is disposed:
  ///
  /// ```dart
  /// bool _isStale(int generation) {
  ///   if (isDisposed) return true;
  ///   return generation != state.generation;
  /// }
  /// ```
  ///
  /// [depth] counts the members followed so far, so that a member that
  /// calls itself ends.
  static bool _isDisposedCheck({required Expression expression, int depth = 0}) {
    final target = switch (expression) {
      MethodInvocation() => expression.target,
      PropertyAccess() => expression.target,
      _ => null,
    };
    final element = switch (expression) {
      MethodInvocation() => expression.methodName.element,
      SimpleIdentifier() => expression.element,
      PropertyAccess() => expression.propertyName.element,
      _ => null,
    };
    if (depth > 3 || element == null || (target != null && target is! ThisExpression)) return false;
    if (element is! MethodElement && element is! GetterElement) return false;
    return switch (_bodyOf(element: element, from: expression)) {
      ExpressionFunctionBody(:final expression) => _meansDisposed(expression: expression, depth: depth + 1),
      BlockFunctionBody(:final block) => _startsWithDisposedTrue(block: block, depth: depth + 1),
      _ => false,
    };
  }

  /// The body of [element], declared in the class that holds [from].
  static FunctionBody? _bodyOf({required Element element, required AstNode from}) {
    final type = from.thisOrAncestorOfType<ClassDeclaration>();
    if (type == null) return null;
    for (final member in type.body.members) {
      if (member is MethodDeclaration && member.declaredFragment?.element == element) {
        final returnType = member.returnType;
        if (returnType is! NamedType || returnType.name.lexeme != 'bool') return null;
        return member.body;
      }
    }
    return null;
  }

  /// Whether [block] starts with `if (isDisposed) ... return true;`.
  static bool _startsWithDisposedTrue({required Block block, required int depth}) {
    final first = block.statements.firstOrNull;
    if (first is! IfStatement ||
        first.elseStatement != null ||
        !_meansDisposed(expression: first.expression, depth: depth)) {
      return false;
    }
    final then = first.thenStatement;
    final last = then is Block ? then.statements.lastOrNull : then;
    return last is ReturnStatement && last.expression is BooleanLiteral && (last.expression! as BooleanLiteral).value;
  }

  /// Whether [expression] reads the `isDisposed` of `ProviderNotifier`.
  static bool isDisposed(Expression expression) {
    final element = switch (expression) {
      SimpleIdentifier() => expression.element,
      PropertyAccess() => expression.propertyName.element,
      PrefixedIdentifier() => expression.identifier.element,
      _ => null,
    };
    if (element is! GetterElement || element.name != 'isDisposed') return false;
    final owner = element.baseElement.enclosingElement;
    return owner is InterfaceElement && owner.name == 'ProviderNotifier' && ProviderFile.isFramework(owner);
  }

  /// Whether [statement] is `if (isDisposed) return;`, or throws instead:
  /// the code after it runs only while the provider is alive.
  static bool isEarlyExit(Statement statement) =>
      statement is IfStatement &&
      statement.elseStatement == null &&
      meansDisposed(statement.expression) &&
      leaves(statement.thenStatement);

  /// Whether [statement] ends with `return` or `throw`.
  static bool leaves(Statement statement) => switch (statement) {
    ReturnStatement() => true,
    ExpressionStatement(:final expression) => expression is ThrowExpression || expression is RethrowExpression,
    Block(:final statements) => statements.isNotEmpty && leaves(statements.last),
    _ => false,
  };

  /// Whether [condition] reads `isDisposed` after [from], such as
  /// `if (await confirm() && !isDisposed)`, where the await comes first.
  static bool readsAfter({required Expression condition, required int from}) {
    final reads = _DisposedReads();
    condition.accept(reads);
    return reads.offsets.any((offset) => offset >= from);
  }
}

/// Where a condition reads `isDisposed`.
final class _DisposedReads extends RecursiveAstVisitor<void> {
  final List<int> offsets = <int>[];

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (DisposedCondition.meansDisposed(node)) {
      offsets.add(node.offset);
    }
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (DisposedCondition.meansDisposed(node)) {
      offsets.add(node.offset);
    }
    super.visitMethodInvocation(node);
  }
}
