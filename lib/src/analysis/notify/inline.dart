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

/// The closures that run where they are written, before the code after
/// them: the callback of `forEach`, `map`, `where` or `sort`, of
/// `List.generate`, or a closure called at once.
///
/// ```dart
/// tasks.forEach((task) => state.items.add(task.id)); // on the spot
/// stream.listen((tasks) => state.tasks = tasks); // later
/// ```
final class Inline {
  /// The methods of `dart:core` that call their callback before they
  /// return.
  static const Set<String> methods = <String>{
    'any',
    'every',
    'expand',
    'firstWhere',
    'fold',
    'forEach',
    'generate',
    'indexWhere',
    'lastIndexWhere',
    'lastWhere',
    'map',
    'putIfAbsent',
    'reduce',
    'removeWhere',
    'retainWhere',
    'singleWhere',
    'skipWhile',
    'sort',
    'takeWhile',
    'update',
    'updateAll',
    'where',
  };

  const Inline._();

  /// Whether [closure] runs where it is written.
  static bool runsOnTheSpot(FunctionExpression closure) {
    final parent = closure.parent;
    if (parent is FunctionExpressionInvocation) {
      return parent.function == closure;
    }
    final list = parent is NamedArgument ? parent.parent : parent;
    final call = list is ArgumentList ? list.parent : null;
    final name = switch (call) {
      MethodInvocation() => call.methodName.name,
      InstanceCreationExpression() => call.constructorName.name?.name,
      _ => null,
    };
    return name != null && methods.contains(name);
  }
}
