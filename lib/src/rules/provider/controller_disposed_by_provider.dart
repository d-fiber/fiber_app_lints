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

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';

/// A warning on a controller of the state, or of the provider itself,
/// that the `dispose` of the provider does not dispose of.
///
/// A controller left alive keeps its listeners and, for an
/// `AnimationController`, its ticker, after the screen closed. A list, a map
/// or a record of controllers is disposed of controller by controller, in a
/// loop or a `forEach`. The `dispose` may call a helper that disposes of
/// them. A controller the provider keeps in a field of its own, such as an
/// `AnimationController` made with `vsync: this`, is checked the same way.
///
/// Bad, then good:
///
/// ```dart
/// final class AddTaskState {
///   TextEditingController title = TextEditingController();
/// }
///
/// final class AddTaskProvider extends ProviderNotifier<AddTaskState> {
///   @override
///   void dispose() {
///     state.title.dispose();
///     super.dispose();
///   }
/// }
/// ```
final class ControllerDisposedByProvider extends AnalysisRule {
  /// The diagnostic: `{0}` is the field, `{1}` the provider, `{2}` how
  /// the provider reads the field, `state.title` or `_animation`.
  static const LintCode code = LintCode(
    'controller_disposed_by_provider',
    "'{0}' is never disposed of by {1}.",
    correctionMessage:
        'Call dispose() on {2}, or on each controller it holds, in the '
        'dispose of {1}, before super.dispose().',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ControllerDisposedByProvider()
    : super(
        name: 'controller_disposed_by_provider',
        description: 'The provider disposes of every controller of its state.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this));
  }
}

/// Reports the controllers that break [ControllerDisposedByProvider].
final class _Visitor extends SimpleAstVisitor<void> {
  final ControllerDisposedByProvider rule;

  _Visitor({required this.rule});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final bodies = _bodiesOf(node);
    for (final provider in ProviderFile.providersOf(node)) {
      final providerElement = provider.declaration.declaredFragment?.element;
      if (providerElement == null) continue;
      final stateKinds = _kindsOf(provider.state.element);
      final providerKinds = <InterfaceElement>{
        for (final kind in _kindsOf(providerElement))
          if (!ProviderFile.isFramework(kind)) kind,
      };
      final calls = _Calls(
        stateKinds: <InterfaceElement>{...stateKinds, ...providerKinds},
        bodies: bodies,
      );
      for (final declaration in node.declarations) {
        final element = _elementOf(declaration);
        if (element == null || !_kindsOf(providerElement).contains(element)) {
          continue;
        }
        for (final member in _membersOf(declaration)) {
          if (member is MethodDeclaration && member.name.lexeme == 'dispose') {
            member.body.accept(calls);
          }
        }
      }
      for (final declaration in node.declarations) {
        final element = _elementOf(declaration);
        final isState = stateKinds.contains(element);
        if (element == null || !(isState || providerKinds.contains(element))) {
          continue;
        }
        for (final member in _membersOf(declaration)) {
          if (member is! FieldDeclaration || member.isStatic) continue;
          for (final variable in member.fields.variables) {
            final type = variable.declaredFragment?.element.type;
            final name = variable.name.lexeme;
            final isDisposed =
                type is InterfaceType &&
                    FlutterElement.isController(type.element)
                ? calls.disposed.contains(name)
                : calls.disposedInside.contains(name);
            if (type == null || !_holdsController(type) || isDisposed) continue;
            rule.reportAtToken(
              variable.name,
              arguments: <Object>[
                name,
                provider.name,
                if (isState) 'state.$name' else name,
              ],
            );
          }
        }
      }
    }
  }

  /// [element] and the classes and mixins it is built from.
  static Set<InterfaceElement> _kindsOf(InterfaceElement element) =>
      <InterfaceElement>{
        element,
        for (final type in element.allSupertypes) type.element,
      };

  static InterfaceElement? _elementOf(CompilationUnitMember declaration) =>
      switch (declaration) {
        ClassDeclaration() => declaration.declaredFragment?.element,
        MixinDeclaration() => declaration.declaredFragment?.element,
        _ => null,
      };

  static List<ClassMember> _membersOf(CompilationUnitMember declaration) =>
      switch (declaration) {
        ClassDeclaration() => declaration.body.members,
        MixinDeclaration() => declaration.body.members,
        _ => const <ClassMember>[],
      };

  /// The bodies of the methods and functions of [unit], by their element,
  /// so that a `dispose` that calls a helper reads the helper too.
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

  /// Whether [type] is a controller, or holds one: a list, a map or a
  /// record of controllers.
  static bool _holdsController(DartType type) => switch (type) {
    InterfaceType() =>
      FlutterElement.isController(type.element) ||
          type.typeArguments.any(_holdsController),
    RecordType() => <RecordTypeField>[
      ...type.positionalFields,
      ...type.namedFields,
    ].any((field) => _holdsController(field.type)),
    _ => false,
  };
}

/// The fields of the state a `dispose` disposes of, following the helpers
/// it calls.
final class _Calls extends RecursiveAstVisitor<void> {
  /// The state and the classes and mixins it is built from.
  final Set<InterfaceElement> stateKinds;

  /// The bodies of the helpers a `dispose` may call.
  final Map<Element, FunctionBody> bodies;

  /// The controllers disposed of, as `state.<name>.dispose()`.
  final Set<String> disposed = <String>{};

  /// The fields whose content is disposed of, such as
  /// `state.<name>.first.dispose()` or a loop over `state.<name>`.
  final Set<String> disposedInside = <String>{};
  final Set<Element> _visited = <Element>{};

  _Calls({required this.stateKinds, required this.bodies});

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    final target = node.realTarget;
    if (name == 'dispose' && target != null) {
      final field = _fieldOf(_unwrapped(target));
      if (field != null) {
        disposed.add(field);
      }
      final inside = _rootFieldOf(target);
      if (inside != null) {
        disposedInside.add(inside);
      }
    }
    if (name == 'forEach' && target != null && _disposes(node.argumentList)) {
      final inside = _rootFieldOf(target);
      if (inside != null) {
        disposedInside.add(inside);
      }
    }
    final element = node.methodName.element?.baseElement;
    final body = element == null ? null : bodies[element];
    if (body != null && _visited.add(element!)) {
      body.accept(this);
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitForStatement(ForStatement node) {
    final parts = node.forLoopParts;
    if (parts is ForEachParts && _disposes(node.body)) {
      final inside = _rootFieldOf(parts.iterable);
      if (inside != null) {
        disposedInside.add(inside);
      }
    }
    super.visitForStatement(node);
  }

  /// The name of the field of the state [expression] reads, or `null`.
  String? _fieldOf(Expression expression) {
    final element = switch (expression) {
      SimpleIdentifier() => expression.element,
      PrefixedIdentifier() => expression.identifier.element,
      PropertyAccess() => expression.propertyName.element,
      _ => null,
    };
    final field = element is PropertyAccessorElement
        ? element.variable
        : element;
    if (field is FieldElement && stateKinds.contains(field.enclosingElement)) {
      return field.name;
    }
    return null;
  }

  /// The name of the field of the state [expression] starts from, such as
  /// `fields` for `state.fields.values.first`, or `null`.
  String? _rootFieldOf(Expression expression) {
    Expression? current = expression;
    while (current != null) {
      final field = _fieldOf(current);
      if (field != null) return field;
      current = switch (current) {
        PrefixedIdentifier() => current.prefix,
        PropertyAccess() => current.realTarget,
        IndexExpression() => current.realTarget,
        MethodInvocation() => current.realTarget,
        PostfixExpression() => current.operand,
        ParenthesizedExpression() => current.expression,
        _ => null,
      };
    }
    return null;
  }

  static Expression _unwrapped(Expression expression) => switch (expression) {
    ParenthesizedExpression() => _unwrapped(expression.expression),
    PostfixExpression(:final operand) => _unwrapped(operand),
    _ => expression,
  };

  /// Whether [node] calls or tears off a `dispose`.
  static bool _disposes(AstNode node) {
    final finder = _DisposeFinder();
    node.accept(finder);
    return finder.found;
  }
}

/// Finds a `dispose`, called or torn off.
final class _DisposeFinder extends RecursiveAstVisitor<void> {
  bool found = false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name == 'dispose') {
      found = true;
    }
  }
}
