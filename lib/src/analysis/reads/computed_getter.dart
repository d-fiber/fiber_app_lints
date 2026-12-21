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

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_app_lints/src/analysis/mutability/in_place_mutation.dart';

/// Whether [getter] is written by hand (`get amount => ...`) and only reads
/// `final` fields of its object, and other such getters and methods: its
/// value never changes, like the `final` fields it reads.
///
/// ```dart
/// final class ReceiptState {
///   final int amountCents;
///   ReceiptState(this.amountCents);
/// }
///
/// extension on ReceiptState {
///   String get amount => format(amountCents); // computed from finals
/// }
/// ```
bool isComputedFromFinals(GetterElement getter) => _isComputed(member: getter, visited: <Element>{});

/// Whether [member], a getter or a method, only reads `final` fields of its
/// object. [visited] holds the members already followed.
bool _isComputed({required ExecutableElement member, required Set<Element> visited}) {
  if (!visited.add(member) || visited.length > 8 || member.isStatic) return false;
  final owner = _ownerOf(member);
  final body = _bodyOf(member);
  if (owner == null || body == null) return false;
  final reads = _MemberReads();
  body.accept(reads);
  if (reads.isWriting) return false;
  for (final name in reads.names) {
    final field = _fieldOf(owner: owner, name: name);
    if (field != null) {
      if (!field.isFinal || field.isLate || inPlaceMutation(field.type) != null) return false;
      continue;
    }
    final other = _computedMemberOf(owner: owner, extension: member.enclosingElement, name: name);
    if (other != null && !_isComputed(member: other, visited: visited)) return false;
  }
  return true;
}

/// The class whose object [member] reads: the class that declares it, or
/// the class an extension extends.
InterfaceElement? _ownerOf(ExecutableElement member) {
  final enclosing = member.enclosingElement;
  if (enclosing is InterfaceElement) return enclosing;
  if (enclosing is! ExtensionElement) return null;
  final type = enclosing.extendedType;
  return type is InterfaceType ? type.element : null;
}

/// The field named [name] of [owner] or of its superclasses, declared as a
/// field, not as a getter.
FieldElement? _fieldOf({required InterfaceElement owner, required String name}) {
  for (final type in <InterfaceElement>[owner, for (final supertype in owner.allSupertypes) supertype.element]) {
    final field = type.getField(name);
    if (field != null && field.isOriginDeclaration) return field;
  }
  return null;
}

/// The getter or the method named [name] of [owner], or of [extension]
/// when [member] is declared in one, written by hand.
ExecutableElement? _computedMemberOf({
  required InterfaceElement owner,
  required Element? extension,
  required String name,
}) {
  final types = <Element>[if (extension is ExtensionElement) extension, owner];
  for (final type in types) {
    final ExecutableElement? found = switch (type) {
      ExtensionElement() => type.getGetter(name) ?? type.getMethod(name),
      InterfaceElement() => type.getGetter(name) ?? type.getMethod(name),
      _ => null,
    };
    if (found != null && (found is! GetterElement || !found.variable.isOriginDeclaration)) return found;
  }
  return null;
}

/// The last unit parsed from each file, by path.
final Map<String, _ParsedUnit> _units = <String, _ParsedUnit>{};

/// A unit and the content it was parsed from.
final class _ParsedUnit {
  final String content;
  final CompilationUnit unit;

  _ParsedUnit({required this.content, required this.unit});
}

/// The body of [member], parsed from the file that declares it.
FunctionBody? _bodyOf(ExecutableElement member) {
  final fragment = member.firstFragment;
  final offset = fragment.nameOffset;
  if (offset == null || member.isAbstract || member.library.uri.isScheme('dart')) return null;
  final source = fragment.libraryFragment.source;
  final String content;
  try {
    content = source.contents.data;
  } on Exception {
    return null;
  }
  var parsed = _units[source.fullName];
  if (parsed == null || parsed.content != content) {
    if (_units.length > 64) _units.clear();
    parsed = _units[source.fullName] = _ParsedUnit(
      content: content,
      unit: parseString(content: content, throwIfDiagnostics: false).unit,
    );
  }
  final finder = _DeclarationAt(offset);
  parsed.unit.accept(finder);
  return finder.body;
}

/// Finds the getter or method whose name starts at [offset].
final class _DeclarationAt extends RecursiveAstVisitor<void> {
  final int offset;
  FunctionBody? body;

  _DeclarationAt(this.offset);

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.name.offset == offset) body = node.body;
  }
}

/// The names a body reads on its own object, `amountCents` or
/// `this.amountCents`, and whether it writes anything.
final class _MemberReads extends RecursiveAstVisitor<void> {
  final Set<String> names = <String>{};
  bool isWriting = false;

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    isWriting = true;
    super.visitAssignmentExpression(node);
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    if (node.operator.lexeme == '++' || node.operator.lexeme == '--') isWriting = true;
    super.visitPostfixExpression(node);
  }

  @override
  void visitPrefixExpression(PrefixExpression node) {
    if (node.operator.lexeme == '++' || node.operator.lexeme == '--') isWriting = true;
    super.visitPrefixExpression(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (_isOwnMember(node)) names.add(node.name);
  }

  /// Whether [node] names a member of the object itself, not of another
  /// value, a label or a declaration.
  static bool _isOwnMember(SimpleIdentifier node) {
    final parent = node.parent;
    return switch (parent) {
      PrefixedIdentifier() => identical(parent.prefix, node),
      PropertyAccess() => identical(parent.propertyName, node) && parent.target is ThisExpression,
      MethodInvocation() =>
        identical(parent.methodName, node) && (parent.target == null || parent.target is ThisExpression),
      Label() || NamedType() => false,
      _ => !node.inDeclarationContext(),
    };
  }
}
