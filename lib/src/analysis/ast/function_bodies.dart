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

/// The bodies of the methods and functions of a file, by their element, so
/// that a check that meets a call of a helper of the file reads the helper
/// too.
///
/// ```dart
/// final bodies = FunctionBodies.of(unit);
/// bodies[invocation.methodName.element]; // the body of the helper called
/// ```
abstract final class FunctionBodies {
  /// The bodies of the methods and functions of [unit], by their element.
  static Map<Element, FunctionBody> of(CompilationUnit unit) {
    final bodies = <Element, FunctionBody>{};
    for (final declaration in unit.declarations) {
      if (declaration is FunctionDeclaration) {
        final element = declaration.declaredFragment?.element;
        if (element != null) {
          bodies[element] = declaration.functionExpression.body;
        }
        continue;
      }
      final members = switch (declaration) {
        ClassDeclaration() => declaration.body.members,
        MixinDeclaration() => declaration.body.members,
        ExtensionDeclaration() => declaration.body.members,
        ExtensionTypeDeclaration() => declaration.body.members,
        EnumDeclaration() => declaration.body.members,
        _ => const <ClassMember>[],
      };
      for (final member in members) {
        if (member is! MethodDeclaration) continue;
        final element = member.declaredFragment?.element;
        if (element != null) {
          bodies[element] = member.body;
        }
      }
    }
    return bodies;
  }
}
