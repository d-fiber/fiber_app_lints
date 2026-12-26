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

/// The closures that run later than the code that gives them, when a
/// future completes or a timer fires: the provider may be disposed by then.
///
/// ```dart
/// _sync.sync().then((result) => state.result = result); // later
/// LaterCallback.runsLater(closure); // true
/// ```
abstract final class LaterCallback {
  /// The methods of `Future` whose callback runs once the future completes.
  static const Set<String> _futureCallbacks = <String>{'then', 'catchError', 'whenComplete', 'timeout'};

  /// Whether [closure] runs later than the code that gives it: a callback
  /// of `then`, `catchError`, `whenComplete` or `timeout` of a `Future`,
  /// of `Timer`, `Timer.periodic`, `Future`, `Future.delayed`,
  /// `Future.microtask` or `scheduleMicrotask`.
  ///
  /// A callback of `listen` is left out: `.store(this)` cancels the
  /// subscription when the provider is disposed.
  static bool runsLater(FunctionExpression closure) {
    var argument = closure.parent;
    if (argument is NamedArgument) {
      argument = argument.parent;
    }
    final call = argument is ArgumentList ? argument.parent : null;
    return switch (call) {
      MethodInvocation() => _isFutureCallback(call),
      InstanceCreationExpression() => _isAsync(
        element: call.constructorName.type.element,
        names: const <String>{'Timer', 'Future'},
      ),
      _ => false,
    };
  }

  static bool _isFutureCallback(MethodInvocation call) {
    final element = call.methodName.element;
    if (element is TopLevelFunctionElement) {
      return element.name == 'scheduleMicrotask' &&
          _isAsync(element: element, names: const <String>{'scheduleMicrotask'});
    }
    if (element is! MethodElement) return false;
    final owner = element.enclosingElement;
    return (_futureCallbacks.contains(element.name) && _isAsync(element: owner, names: const <String>{'Future'})) ||
        (element.isStatic && _isAsync(element: owner, names: const <String>{'Future', 'Timer'}));
  }

  /// Whether [element] is one of [names], declared by `dart:async`.
  static bool _isAsync({required Element? element, required Set<String> names}) =>
      element != null && names.contains(element.name) && element.library?.uri.toString() == 'dart:async';
}
