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

/// Whether [expression] is in a constant context: inside a `const`
/// creation, list, map, set, record or variable, the default value of a
/// parameter, an annotation, a pattern or a `case`, the arguments of an
/// enum value, or an initializer of a `const` constructor.
///
/// A value of `Theme` read through a getter is never a constant, so the
/// quick fixes that would write one there are not offered.
///
/// ```dart
/// insideConstant(radius); // true inside const BoxDecoration(...)
/// insideConstant(duration); // true in {Duration d = const Duration(milliseconds: 300)}
/// ```
bool insideConstant(Expression expression) {
  for (AstNode? parent = expression.parent; parent != null; parent = parent.parent) {
    switch (parent) {
      case InstanceCreationExpression(:final isConst) when isConst:
        return true;
      case DotShorthandConstructorInvocation(:final isConst) when isConst:
        return true;
      case TypedLiteral(:final isConst) when isConst:
        return true;
      case RecordLiteral(:final isConst) when isConst:
        return true;
      case VariableDeclarationList(:final isConst) when isConst:
        return true;
      case FormalParameterDefaultClause() || Annotation() || DartPattern() || SwitchCase() || EnumConstantArguments():
        return true;
      case ConstructorInitializer(parent: ConstructorDeclaration(constKeyword: _?)):
        return true;
      case FunctionBody() || FunctionExpression() || ClassMember() || CompilationUnitMember():
        return false;
    }
  }
  return false;
}
