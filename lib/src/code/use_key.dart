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

/// The key a use of [element] is counted on, the same in every file: its
/// library, its class for a member, and its name. A getter or a setter
/// counts on its variable, and a constructor on its class.
String? useKeyOf(Element? element) {
  if (element == null) return null;
  var target = element.baseElement;
  if (target is PropertyAccessorElement) target = target.variable.baseElement;
  if (target is ConstructorElement) target = target.enclosingElement;
  final owner = target.enclosingElement;
  final member = owner == null || owner is LibraryElement ? '' : '${owner.name}.';
  return '${target.library?.uri}#$member${target.name}';
}

/// The keys of the declarations a file names, its declarations, its
/// comments and the names of its `show` and `hide` left out.
final class UseKeys extends RecursiveAstVisitor<void> {
  /// The keys read.
  final Set<String> keys = <String>{};

  /// Reads the keys [unit] names.
  void read(CompilationUnit unit) => unit.accept(this);

  @override
  void visitComment(Comment node) {}

  @override
  void visitHideCombinator(HideCombinator node) {}

  @override
  void visitNamedType(NamedType node) {
    _add(node.element);
    super.visitNamedType(node);
  }

  @override
  void visitShowCombinator(ShowCombinator node) {}

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!node.inDeclarationContext()) _add(node.element);
    super.visitSimpleIdentifier(node);
  }

  void _add(Element? element) {
    final key = useKeyOf(element);
    if (key != null) keys.add(key);
  }
}

/// The offsets of the names of a file that read the declaration of a key.
final class UseOffsets extends RecursiveAstVisitor<void> {
  /// The key of the declaration.
  final String? key;

  /// The offsets read.
  final List<int> offsets = <int>[];

  /// The offsets of the names that read the declaration of [key].
  UseOffsets(this.key);

  /// Reads the offsets of [unit].
  void read(CompilationUnit unit) => unit.accept(this);

  @override
  void visitComment(Comment node) {}

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!node.inDeclarationContext() && useKeyOf(node.element) == key) offsets.add(node.offset);
    super.visitSimpleIdentifier(node);
  }
}
