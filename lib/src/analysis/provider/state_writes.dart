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

/// The fields of a state that a file changes after the state is created,
/// such as `state.count++` or `state..tasks = tasks`.
final class StateWrites extends RecursiveAstVisitor<void> {
  final InterfaceElement _state;
  final Set<String> _fields = <String>{};

  StateWrites._(this._state);

  /// The names of the fields of [state] that [units] change: the units of
  /// a library, its parts included.
  static Set<String> of({
    required Iterable<CompilationUnit> units,
    required InterfaceElement state,
  }) {
    final writes = StateWrites._(state);
    for (final unit in units) {
      unit.accept(writes);
    }
    return writes._fields;
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    _record(node.writeElement);
    super.visitAssignmentExpression(node);
  }

  @override
  void visitPrefixExpression(PrefixExpression node) {
    _record(node.writeElement);
    super.visitPrefixExpression(node);
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    _record(node.writeElement);
    super.visitPostfixExpression(node);
  }

  void _record(Element? written) {
    if (written is PropertyAccessorElement &&
        written.variable.enclosingElement == _state) {
      final name = written.variable.name;
      if (name != null) {
        _fields.add(name);
      }
    }
  }
}
