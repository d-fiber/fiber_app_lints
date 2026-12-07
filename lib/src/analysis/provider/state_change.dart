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
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';

/// What changes the state of a provider: a field written, such as
/// `state.count++`, `state..title = title` or `state.tasks[0] = task`, or a
/// list or a map of the state changed in place, such as
/// `state.tasks.add(task)`. The write goes through the `state` of the
/// provider, or is made by the state itself, in a member of an extension
/// on it: a local or another object of the same class is not the state.
///
/// The rules of the providers read it to know where the screen has
/// something new to show:
///
/// ```dart
/// final changes = StateChange.of(provider);
/// final field = changes.fieldChangedBy(node);
/// ```
final class StateChange {
  /// The methods of a list, a map, a set or a controller that change it.
  static const Set<String> mutations = <String>{
    'add',
    'addAll',
    'insert',
    'insertAll',
    'remove',
    'removeAt',
    'removeLast',
    'removeRange',
    'removeWhere',
    'retainWhere',
    'clear',
    'sort',
    'shuffle',
    'fillRange',
    'setAll',
    'setRange',
    'replaceRange',
    'putIfAbsent',
    'update',
    'updateAll',
    'addEntries',
  };

  /// The state, with the classes and mixins it is built from.
  final Set<InterfaceElement> states;

  /// The changes of the [states].
  const StateChange(this.states);

  /// The changes of the state of [provider], and of the classes and mixins
  /// of the app it is built from.
  factory StateChange.of(ProviderDeclaration provider) {
    final state = provider.state.element;
    return StateChange(<InterfaceElement>{
      state,
      for (final type in state.allSupertypes)
        if (!ProviderFile.isFramework(type.element)) type.element,
    });
  }

  /// The field of the state that [node] writes or changes in place, or
  /// `null` when [node] leaves the state as it is.
  ///
  /// The field is the first one after `state`: `items` for
  /// `state.items[0].done = true`.
  FieldElement? fieldChangedBy(AstNode node) => switch (node) {
    AssignmentExpression(:final leftHandSide) => _written(
      leftHandSide,
      element: node.writeElement,
    ),
    PrefixExpression(:final operand) => _written(
      operand,
      element: node.writeElement,
    ),
    PostfixExpression(:final operand) => _written(
      operand,
      element: node.writeElement,
    ),
    MethodInvocation(:final realTarget?) =>
      mutations.contains(node.methodName.name)
          ? _written(realTarget, element: null)
          : null,
    _ => null,
  };

  /// Whether [expression] is the `state` of the provider, written `state`
  /// or `this.state`, and not a local or another object named `state`.
  static bool isState(Expression expression) {
    final element = switch (expression) {
      SimpleIdentifier() => expression.element,
      PropertyAccess(:final target) when target is ThisExpression =>
        expression.propertyName.element,
      _ => null,
    };
    final getter = element is PropertyAccessorElement
        ? element.baseElement
        : null;
    final owner = getter?.enclosingElement;
    return getter != null &&
        getter.variable.name == 'state' &&
        owner is InterfaceElement &&
        owner.name == 'ProviderNotifier' &&
        ProviderFile.isFramework(owner);
  }

  /// The field of the state that [written] goes through, when [written]
  /// starts at the `state` of the provider: `task` for
  /// `state.task.done`, never for `other.done` or a local `state`.
  /// [element] is what an assignment writes, which its name does not hold.
  FieldElement? _written(Expression written, {required Element? element}) {
    if (written is SimpleIdentifier && _isInsideState(written)) {
      return fieldOf(element ?? written.element);
    }
    var root = _targetOf(written);
    final next = root;
    while (root != null && !isState(root)) {
      root = _targetOf(root);
    }
    if (root == null) return null;
    final direct = fieldOf(element);
    if (direct != null && identical(next, root)) return direct;
    return fieldIn(written) ?? direct;
  }

  /// Whether [node] is in the code of the state itself: a member of the
  /// state, of one of its mixins, or of an extension on it, where a field
  /// is written by its bare name, such as `error = 'Not saved.'`.
  bool _isInsideState(AstNode node) {
    for (var parent = node.parent; parent != null; parent = parent.parent) {
      final element = switch (parent) {
        ExtensionDeclaration() =>
          parent.declaredFragment?.element.extendedType.element,
        ClassDeclaration() => parent.declaredFragment?.element,
        MixinDeclaration() => parent.declaredFragment?.element,
        _ => null,
      };
      if (element != null || parent is CompilationUnit) {
        return element != null && states.contains(element);
      }
    }
    return false;
  }

  /// The field of the state behind [element], a field or its getter or
  /// setter, or `null` when [element] is not one of the state.
  FieldElement? fieldOf(Element? element) {
    final field = element is PropertyAccessorElement
        ? element.variable
        : element;
    if (field is! FieldElement || field.isStatic) return null;
    return states.contains(field.enclosingElement) ? field.baseElement : null;
  }

  /// The first field of the state that [expression] goes through, such as
  /// `items` for `this.state.items[0].tags`, or `null` when it does not go
  /// through the state.
  FieldElement? fieldIn(Expression expression) {
    FieldElement? found;
    Expression? current = expression;
    while (current != null) {
      found = fieldOf(_elementOf(current)) ?? found;
      current = _targetOf(current);
    }
    return found;
  }

  /// Whether [expression] goes through `state` or a field of the state, as
  /// `state`, `this.state.items[0]` or `state.title.text` do.
  bool readsState(Expression expression) {
    Expression? current = expression;
    while (current != null) {
      final name = switch (current) {
        SimpleIdentifier() => current.name,
        PropertyAccess() => current.propertyName.name,
        PrefixedIdentifier() => current.identifier.name,
        _ => null,
      };
      if ((name == 'state' && isState(current)) ||
          fieldOf(_elementOf(current)) != null) {
        return true;
      }
      current = _targetOf(current);
    }
    return false;
  }

  static Element? _elementOf(Expression expression) => switch (expression) {
    SimpleIdentifier() => expression.element,
    PrefixedIdentifier() => expression.identifier.element,
    PropertyAccess() => expression.propertyName.element,
    _ => null,
  };

  static Expression? _targetOf(Expression expression) => switch (expression) {
    PrefixedIdentifier() => expression.prefix,
    PropertyAccess() => expression.realTarget,
    IndexExpression() => expression.realTarget,
    MethodInvocation() => expression.realTarget,
    PostfixExpression() => expression.operand,
    ParenthesizedExpression() => expression.expression,
    _ => null,
  };
}
