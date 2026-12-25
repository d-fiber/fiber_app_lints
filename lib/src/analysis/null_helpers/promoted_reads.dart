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
import 'package:analyzer/dart/element/nullability_suffix.dart';

/// Finds a read of a value, after an offset, whose type cannot be `null`.
///
/// ```dart
/// PromotedReads.isAfter(value: text, end: check.end); // text.length after `text != null &&`
/// ```
final class PromotedReads extends RecursiveAstVisitor<void> {
  /// The code of the value.
  final String source;

  /// Where the reads start.
  final int after;

  /// Whether a read was found.
  bool isFound = false;

  /// The reads of [source] after [after].
  PromotedReads({required this.source, required this.after});

  /// Whether the code after [end], in the same function, reads [value] as
  /// a value that cannot be `null`, which only the check made it.
  static bool isAfter({required Expression value, required int end}) {
    final body = value.thisOrAncestorOfType<FunctionBody>();
    final scope = body ?? value.thisOrAncestorOfType<CompilationUnit>();
    if (scope == null) return false;
    final finder = PromotedReads(source: value.toSource(), after: end);
    scope.accept(finder);
    return finder.isFound;
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) => _check(node);

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    _check(node);
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    _check(node);
    super.visitPropertyAccess(node);
  }

  void _check(Expression node) {
    if (isFound || node.offset < after || node.toSource() != source) return;
    final parent = node.parent;
    if (parent is AssignmentExpression && parent.leftHandSide == node) return;
    final type = node.staticType;
    if (type != null && type.nullabilitySuffix == NullabilitySuffix.none) isFound = true;
  }
}
