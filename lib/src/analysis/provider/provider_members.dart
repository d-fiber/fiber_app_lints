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
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/provider/state_change.dart';

/// A provider with the code of its file it calls: its own members, the
/// functions of the file and the members of the extensions of the file.
///
/// The rules of `notifyListeners()` read through these calls, so that a
/// helper counts for what it does where it is called:
///
/// ```dart
/// void setTitle(String title) {
///   state._title = title;
///   _clearError(); // notifies, so setTitle notifies too
/// }
/// ```
final class ProviderMembers {
  /// The provider.
  final ProviderDeclaration provider;

  /// What changes its state.
  final StateChange changes;

  /// The bodies of the code of the file the provider can call, by element.
  final Map<Element, FunctionBody> bodies;
  final Map<Element, bool> _notifies = <Element, bool>{};

  /// The members of [provider], declared in [unit].
  ProviderMembers({required this.provider, required CompilationUnit unit})
    : changes = StateChange.of(provider),
      bodies = _bodiesOf(unit);

  /// Whether [node] is a call to `notifyListeners()` of the provider.
  static bool isNotify(AstNode node) =>
      node is MethodInvocation &&
      node.methodName.name == 'notifyListeners' &&
      switch (node.target) {
        null || ThisExpression() || SuperExpression() => true,
        _ => false,
      };

  /// The member of the file that [node] calls, a method, a function or a
  /// setter, or `null` when [node] calls none.
  Element? calleeOf(AstNode node) {
    final element = switch (node) {
      MethodInvocation() => node.methodName.element?.baseElement,
      AssignmentExpression() => node.writeElement?.baseElement,
      _ => null,
    };
    return bodies.containsKey(element) ? element : null;
  }

  /// Whether [member] calls `notifyListeners()`, itself or through
  /// another member, even in a closure or on one path only.
  bool notifies(Element member) {
    final known = _notifies[member];
    if (known != null) return known;
    _notifies[member] = false;
    final finder = _NotifyFinder(this);
    bodies[member]?.accept(finder);
    return _notifies[member] = finder.found;
  }

  /// The private methods of the provider used as values, such as
  /// `_onTasks` in `stream.listen(_onTasks)`: they run from outside.
  Set<Element> tornOff() {
    final finder = _TearOffFinder(this);
    provider.declaration.accept(finder);
    return finder.found;
  }

  static Map<Element, FunctionBody> _bodiesOf(CompilationUnit unit) {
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
        _ => const <ClassMember>[],
      };
      for (final member in members) {
        final element = member is MethodDeclaration
            ? member.declaredFragment?.element.baseElement
            : null;
        if (element != null && member is MethodDeclaration) {
          bodies[element] = member.body;
        }
      }
    }
    return bodies;
  }
}

/// Whether a body calls `notifyListeners()`, itself or through a member.
final class _NotifyFinder extends RecursiveAstVisitor<void> {
  final ProviderMembers members;
  bool found = false;

  _NotifyFinder(this.members);

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final callee = members.calleeOf(node);
    if (ProviderMembers.isNotify(node) ||
        (callee != null && members.notifies(callee))) {
      found = true;
    }
    super.visitMethodInvocation(node);
  }
}

/// The private methods of a provider used as values.
final class _TearOffFinder extends RecursiveAstVisitor<void> {
  final ProviderMembers members;
  final Set<Element> found = <Element>{};

  _TearOffFinder(this.members);

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element?.baseElement;
    final parent = node.parent;
    final isCalled = parent is MethodInvocation && parent.methodName == node;
    if (element is MethodElement &&
        !isCalled &&
        members.bodies.containsKey(element)) {
      found.add(element);
    }
    super.visitSimpleIdentifier(node);
  }
}
