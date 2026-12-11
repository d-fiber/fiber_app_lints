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
import 'package:analyzer/dart/element/element.dart';

/// A member a provider, its state or one of their extensions declares, as
/// the checks of unused members judge it: its name, where it is reported,
/// and its element, to find who reads it.
///
/// The constructors and the members that override another one, written
/// with `@override` or not, are never listed: something else calls them.
///
/// ```dart
/// for (final member in DeclaredMember.of(classMember)) {
///   member.name.lexeme; // title
/// }
/// ```
final class DeclaredMember {
  /// The name of the member, where it is reported.
  final Token name;

  /// The member, or `null` when it is not resolved.
  final Element? element;

  /// The member [name], whose element is [element].
  const DeclaredMember({required this.name, required this.element});

  /// The names [member] declares, or none for a constructor or an
  /// override.
  static List<DeclaredMember> of(ClassMember member) {
    if (member is ConstructorDeclaration || member.metadata.any((note) => note.name.name == 'override')) {
      return const <DeclaredMember>[];
    }
    final declared = <DeclaredMember>[
      if (member is MethodDeclaration) DeclaredMember(name: member.name, element: member.declaredFragment?.element),
      if (member is FieldDeclaration)
        for (final variable in member.fields.variables)
          DeclaredMember(name: variable.name, element: variable.declaredFragment?.element),
    ];
    return <DeclaredMember>[
      for (final candidate in declared)
        if (!_overrides(candidate.element)) candidate,
    ];
  }

  /// Whether [element] overrides a member of a class its class extends,
  /// implements or mixes in, written with `@override` or not.
  static bool _overrides(Element? element) {
    final owner = element?.enclosingElement;
    final name = element is PropertyAccessorElement ? element.variable.name : element?.name;
    if (owner is! InterfaceElement || name == null || name.startsWith('_')) {
      return false;
    }
    return owner.allSupertypes.any(
      (type) =>
          type.element.getMethod(name) != null ||
          type.element.getGetter(name) != null ||
          type.element.getSetter(name) != null,
    );
  }
}
