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
import 'package:analyzer/dart/element/element.dart';

/// The members a class overrides, and those of them that Fiber gives a
/// value of its own.
///
/// A part of the theme declares the values Fiber requires as abstract
/// getters, which the app writes with `@override`, and the values Fiber
/// gives a default for as getters with a body, which the app writes as its
/// own values, with no `@override`, when it wants another one:
///
/// ```dart
/// final overridden = FiberOverrides.overriddenBy(getter); // [FiberInteraction.pressed]
/// FiberOverrides.isOptional(overridden.first); // true: Fiber gives it a value
/// ```
final class FiberOverrides {
  const FiberOverrides._();

  /// The start of the URI of every library of the app package of Fiber.
  static const String _package = 'package:fiber_app/';

  /// The members [member] overrides: for each of its getters and setters,
  /// the one of the classes its class extends, implements or mixes in.
  /// None for a static member, or a member of an extension.
  static List<ExecutableElement> overriddenBy(ClassMember member) {
    final elements = switch (member) {
      MethodDeclaration(:final isStatic, :final declaredFragment) when !isStatic => <Element?>[
        declaredFragment?.element,
      ],
      FieldDeclaration(:final isStatic, :final fields) when !isStatic => <Element?>[
        for (final variable in fields.variables)
          if (variable.declaredFragment?.element case final FieldElement field) ...<Element?>[
            field.getter,
            field.setter,
          ],
      ],
      _ => const <Element?>[],
    };
    return <ExecutableElement>[
      for (final element in elements)
        if (_overriddenBy(element) case final ExecutableElement overridden) overridden,
    ];
  }

  /// Whether [overridden] is a member of Fiber that has a value of its
  /// own, which a class of the app overrides or leaves as it is.
  static bool isOptional(ExecutableElement overridden) =>
      !overridden.isAbstract && overridden.library.uri.toString().startsWith(_package);

  /// The member [element] overrides, or `null` when it overrides none.
  static ExecutableElement? _overriddenBy(Element? element) {
    final owner = element?.enclosingElement;
    final name = element?.lookupName;
    if (element == null || owner is! InterfaceElement || name == null) return null;
    return owner.getInheritedMember(Name.forLibrary(element.library, name));
  }
}
