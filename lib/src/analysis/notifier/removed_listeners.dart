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
import 'package:fiber_app_lints/src/analysis/notifier/listener_registration.dart';

/// The listeners that the `dispose()` of [declaration] removes, one for each
/// `x.removeListener(callback)` it calls, itself or through a method of the
/// same class, such as `_stopListening()`.
///
/// ```dart
/// @override
/// void dispose() {
///   other.removeListener(_onZone); // other, _onZone
///   super.dispose();
/// }
/// ```
Set<ListenerRegistration> listenersRemovedInDispose(Declaration declaration) {
  final methods = <String, MethodDeclaration>{
    if (declaration
        case ClassDeclaration(:final body) || MixinDeclaration(:final body))
      for (final member in body.members)
        if (member is MethodDeclaration) member.name.lexeme: member,
  };
  final finder = _RemovalFinder(methods);
  methods['dispose']?.accept(finder);
  return finder.removed;
}

/// Collects the `removeListener` calls of `dispose()`, and of the methods
/// of the same class it calls, such as `_stopListening()`, each read once.
final class _RemovalFinder extends RecursiveAstVisitor<void> {
  final Map<String, MethodDeclaration> methods;
  final Set<ListenerRegistration> removed = {};
  final Set<String> _visited = {'dispose'};

  _RemovalFinder(this.methods);

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.realTarget;
    final arguments = node.argumentList.arguments;
    final name = node.methodName.name;
    if (name == 'removeListener' && target != null && arguments.length == 1) {
      removed.add(
        ListenerRegistration.of(target: target, callback: arguments.single),
      );
    }
    final helper = methods[name];
    if ((target == null || target is ThisExpression) &&
        helper != null &&
        _visited.add(name)) {
      helper.accept(this);
    }
    super.visitMethodInvocation(node);
  }
}
