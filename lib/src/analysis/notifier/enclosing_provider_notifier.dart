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
import 'package:fiber_app_lints/src/analysis/types/provider_declarations.dart';

/// The class or mixin declaration extending `ProviderNotifier` whose
/// instance member contains [node], or null.
///
/// Static members, factory constructors and top-level functions do not
/// count: they have no notifier whose lifetime a subscription or a listener
/// could follow.
Declaration? enclosingProviderNotifier(AstNode node) {
  for (
    var ancestor = node.parent;
    ancestor != null;
    ancestor = ancestor.parent
  ) {
    switch (ancestor) {
      case MethodDeclaration(:final isStatic) when isStatic:
        return null;
      case FieldDeclaration(:final isStatic) when isStatic:
        return null;
      case ConstructorDeclaration(:final factoryKeyword)
          when factoryKeyword != null:
        return null;
      case FunctionDeclaration() when ancestor.parent is CompilationUnit:
        return null;
      case Declaration(
        declaredFragment: Fragment(element: final InterfaceElement element),
      ):
        return isProviderNotifierSubclass(element) ? ancestor : null;
      case CompilationUnit():
        return null;
    }
  }
  return null;
}
