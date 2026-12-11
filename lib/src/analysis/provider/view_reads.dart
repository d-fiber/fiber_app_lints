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

/// The names a view reads on its provider, its state or their classes:
/// `provider.save()`, `provider?.save()`, `provider..save()`,
/// `provider.state.title`, `state.title` after
/// `final state = provider.state;`, `AddTaskProvider.maxLength`.
final class ViewReads extends RecursiveAstVisitor<void> {
  /// The names of the provider and the state.
  final Set<String> types;

  /// The names read.
  final Set<String> names = <String>{};

  /// The variables of the view that hold the provider or its state.
  final Set<String> _roots = <String>{'provider'};

  /// Reads the views of the provider and the state named [types].
  ViewReads(this.types);

  /// Forgets the variables of the view read last.
  void clearLocals() {
    _roots
      ..clear()
      ..add('provider');
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.realTarget;
    if (target != null && _isRead(target)) {
      names.add(node.methodName.name);
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitPatternField(PatternField node) {
    final pattern = node.parent;
    final name = node.effectiveName;
    if (pattern is ObjectPattern && types.contains(pattern.type.name.lexeme) && name != null) {
      names.add(name);
    }
    super.visitPatternField(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (_isRead(node.prefix)) {
      names.add(node.identifier.name);
    }
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (_isRead(node.realTarget)) {
      names.add(node.propertyName.name);
    }
    super.visitPropertyAccess(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    final parameters = node.parameters?.parameters ?? <FormalParameter>[];
    for (final parameter in parameters) {
      final name = parameter.name?.lexeme;
      if (name != null && _isTypedAsProvider(parameter)) {
        _roots.add(name);
      }
    }
    final argument = node.parent;
    if (argument is NamedArgument &&
        _callbacks.contains(argument.name.lexeme) &&
        _isOfProvider(argument.parent?.parent) &&
        parameters.isNotEmpty) {
      final name = parameters[parameters.length == 3 ? 1 : 0].name?.lexeme;
      if (name != null) {
        _roots.add(name);
      }
    }
    super.visitFunctionExpression(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final initializer = node.initializer;
    if (initializer != null && _holdsProvider(initializer)) {
      _roots.add(node.name.lexeme);
    }
    super.visitVariableDeclaration(node);
  }

  /// The arguments of `Provider` and `ProviderBuilder` whose callback
  /// gets the provider: first, or second after the context in
  /// `builder: (context, provider, child)`.
  static const Set<String> _callbacks = <String>{'builder', 'childBuilder', 'select'};

  /// Whether [parameter] is declared with the type of the provider or of
  /// its state, as `(TasksProvider tasks) => ...`.
  bool _isTypedAsProvider(FormalParameter parameter) {
    final type = parameter.type;
    return type is NamedType && types.contains(type.name.lexeme);
  }

  /// Whether [call] builds a `Provider` or a `ProviderBuilder`, or names
  /// the provider in its type arguments, as `ProviderBuilder<TasksProvider>`.
  bool _isOfProvider(AstNode? call) {
    final name = switch (call) {
      InstanceCreationExpression(:final constructorName) => constructorName.type.name.lexeme,
      MethodInvocation(:final Identifier target) => target.name,
      MethodInvocation(:final methodName) => methodName.name,
      _ => null,
    };
    final arguments = switch (call) {
      InstanceCreationExpression(:final constructorName) => constructorName.type.typeArguments,
      MethodInvocation(:final typeArguments) => typeArguments,
      _ => null,
    };
    return (name?.startsWith('Provider') ?? false) ||
        (arguments?.arguments.any((type) => type is NamedType && types.contains(type.name.lexeme)) ?? false);
  }

  /// Whether a member read on [target] is a member of the provider, of its
  /// state, or a static member of their classes.
  bool _isRead(Expression target) =>
      _holdsProvider(target) || (target is SimpleIdentifier && types.contains(target.name));

  /// Whether [expression] is the provider or its state.
  bool _holdsProvider(Expression expression) => switch (expression) {
    ParenthesizedExpression(:final expression) => _holdsProvider(expression),
    PostfixExpression(:final operand) => _holdsProvider(operand),
    AsExpression(:final expression) => _holdsProvider(expression),
    SimpleIdentifier(:final name) => _roots.contains(name),
    PrefixedIdentifier(:final prefix, :final identifier) => identifier.name == 'state' && _holdsProvider(prefix),
    PropertyAccess(:final realTarget, :final propertyName) =>
      propertyName.name == 'state' && _holdsProvider(realTarget),
    MethodInvocation(:final typeArguments?) => typeArguments.arguments.any(
      (type) => type is NamedType && types.contains(type.name.lexeme),
    ),
    _ => false,
  };
}
