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
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';

/// The element of the [index]th parameter of [closure], or null when it has
/// fewer parameters.
FormalParameterElement? closureParameter({
  required FunctionExpression closure,
  required int index,
}) {
  final parameters = closure.parameters?.parameters;
  if (parameters == null || parameters.length <= index) return null;
  return parameters[index].declaredFragment?.element;
}

/// The expressions [closure] returns: the expression of an arrow body, or
/// the value of each `return` of a block body (not those of nested
/// closures).
List<Expression> returnedExpressions(FunctionExpression closure) {
  final body = closure.body;
  if (body is ExpressionFunctionBody) return [body.expression];
  final returned = <Expression>[];
  body.accept(_ReturnCollector(returned));
  return returned;
}

/// Collects the values returned by a block body, skipping nested closures.
final class _ReturnCollector extends RecursiveAstVisitor<void> {
  /// The returned values, in source order.
  final List<Expression> returned;

  /// A collector adding to [returned].
  _ReturnCollector(this.returned);

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitReturnStatement(ReturnStatement node) {
    final expression = node.expression;
    if (expression != null) returned.add(expression);
  }
}
