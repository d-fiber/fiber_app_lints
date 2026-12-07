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
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_app_lints/src/analysis/notifier/enclosing_provider_notifier.dart';
import 'package:fiber_app_lints/src/analysis/types/type_predicates.dart';

/// A `stream.listen(...)` in a `ProviderNotifier` whose subscription is
/// thrown away, so it is never cancelled.
///
/// `unstored_subscription` reports it, and `AddStore` uses [subscription]
/// and [voidCall] to decide where `.store(this)` goes.
final class UnstoredListen {
  /// The `listen(...)` invocation.
  final MethodInvocation listen;

  /// The outermost expression whose value is still the subscription:
  /// [listen] itself, or a parenthesized or cascade expression on it.
  final Expression subscription;

  /// The `void` method called on [subscription] (`.onDone(g)`), if any.
  final MethodInvocation? voidCall;

  /// The unstored [listen], whose value is [subscription], followed by
  /// [voidCall].
  const UnstoredListen._({
    required this.listen,
    required this.subscription,
    required this.voidCall,
  });

  /// [node] as an unstored `listen(...)` of a `ProviderNotifier`, or null.
  ///
  /// A subscription counts as stored when `.store(...)` is called on it or
  /// when its value is used: assigned, returned, passed, `.cancel()`. It is
  /// thrown away in `stream.listen(f);`, `stream..listen(f);`,
  /// `stream.listen(f).onDone(g);` and `void init() => stream.listen(f);`.
  static UnstoredListen? of(MethodInvocation node) {
    if (!_isListenOnStream(node)) return null;
    if (enclosingProviderNotifier(node) == null) return null;

    Expression current = node;
    while (true) {
      final parent = current.parent;
      switch (parent) {
        case ParenthesizedExpression():
          current = parent;
        case MethodInvocation(:final methodName) when parent.target == current:
          if (methodName.name == 'store') return null;
          if (_voidSubscriptionMethods.contains(methodName.name) &&
              _isDiscarded(parent)) {
            return UnstoredListen._(
              listen: node,
              subscription: current,
              voidCall: parent,
            );
          }
          // `.cancel()`, `.asFuture()`, an extension method: the subscription
          // is used.
          return null;
        case CascadeExpression() when parent.target == current:
          if (_storesInCascade(parent)) return null;
          current = parent;
        case CascadeExpression():
          // `stream..listen(f)`: the value of a cascade section is dropped.
          return UnstoredListen._(
            listen: node,
            subscription: current,
            voidCall: null,
          );
        default:
          return _isDiscarded(current)
              ? UnstoredListen._(
                  listen: node,
                  subscription: current,
                  voidCall: null,
                )
              : null;
      }
    }
  }
}

/// Methods of `StreamSubscription` that return `void`.
const _voidSubscriptionMethods = {
  'onData',
  'onError',
  'onDone',
  'pause',
  'resume',
};

/// Whether [node] is a `listen(...)` on a `Stream` that returns a
/// `StreamSubscription`.
bool _isListenOnStream(MethodInvocation node) {
  if (node.methodName.name != 'listen') return false;
  final target = node.realTarget;
  return target != null &&
      _isStream(target.staticType) &&
      _isSubscription(node.staticType);
}

/// Whether a section of [cascade] calls `store`.
bool _storesInCascade(CascadeExpression cascade) => cascade.cascadeSections.any(
  (section) =>
      section is MethodInvocation && section.methodName.name == 'store',
);

/// Whether the value of [expression] is thrown away: it is an expression
/// statement, or the body of an arrow function returning `void`.
bool _isDiscarded(Expression expression) {
  final parent = expression.parent;
  if (parent is ExpressionStatement) return true;
  if (parent is VariableDeclaration && parent.initializer == expression) {
    return _isNeverRead(parent);
  }
  if (parent is ExpressionFunctionBody) {
    if (parent.isAsynchronous || parent.isGenerator) return false;
    return _returnsVoid(parent.parent);
  }
  return false;
}

/// Whether [function], a method or a closure, returns `void`.
bool _returnsVoid(AstNode? function) {
  switch (function) {
    case MethodDeclaration():
      return function.declaredFragment?.element.returnType is VoidType;
    case FunctionExpression():
      final declaration = function.parent;
      if (declaration is FunctionDeclaration) {
        return declaration.declaredFragment?.element.returnType is VoidType;
      }
      final type = function.staticType;
      if (type is FunctionType && type.returnType is VoidType) return true;
      // `onTap: () => stream.listen(f)` with `void Function()? onTap`.
      final expected = function.correspondingParameter?.type;
      return expected is FunctionType && expected.returnType is VoidType;
    default:
      return false;
  }
}

/// Whether [type], or the bound of a type parameter, is a `Stream`.
bool _isStream(DartType? type) {
  final resolved = type is TypeParameterType ? type.bound : type;
  return resolved is InterfaceType &&
      _hasDartAsyncType(type: resolved, name: 'Stream');
}

/// Whether [type] is a `StreamSubscription`.
bool _isSubscription(DartType? type) =>
    type is InterfaceType &&
    _hasDartAsyncType(type: type, name: 'StreamSubscription');

/// Whether [type] is, or is a subtype of, the `dart:async` class [name].
bool _hasDartAsyncType({required InterfaceType type, required String name}) =>
    typeOrSupertypeMatches(
      type: type,
      test: (supertype) =>
          supertype.element.name == name &&
          supertype.element.library.isDartAsync,
    );

/// Whether the local variable [declaration] is never used after it is set:
/// `final subscription = stream.listen(f);` and nothing else, so the
/// subscription is lost like a discarded one.
bool _isNeverRead(VariableDeclaration declaration) {
  final element = declaration.declaredFragment?.element;
  final body = declaration.thisOrAncestorOfType<FunctionBody>();
  if (element is! LocalVariableElement || body == null) return false;
  final uses = _Uses(element);
  body.accept(uses);
  return !uses.found;
}

/// Finds a use of [variable].
final class _Uses extends RecursiveAstVisitor<void> {
  final LocalVariableElement variable;
  bool found = false;

  _Uses(this.variable);

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!node.inDeclarationContext() && node.element == variable) {
      found = true;
    }
  }
}
