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
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/provider/state_writes.dart';

/// A warning on a state that holds more than its variables.
///
/// A state only holds what the screen shows. A variable with its value
/// written in place is not `final`: the provider changes it. A controller
/// of Flutter, such as a `TextEditingController`, is created once with the
/// state and stays `final`, and so does a `List`, a `Set` or a `Map` that
/// the provider changes in place, such as `state.items.add(item)`. A
/// variable
/// given to the constructor is `final` when it never changes, and stays
/// without `final` when the provider updates it, such as a value followed
/// from a stream of `Services`. A computation
/// between variables goes in an extension at the bottom of the file,
/// private for the provider, `<State>Extension` for the view.
///
/// Bad, then good:
///
/// ```dart
/// final class CounterState {
///   int step;
///   final int count = 0;
///
///   CounterState({required this.step});
///
///   bool get isEmpty => count == 0;
/// }
///
/// final class CounterState {
///   final int step;
///   int count = 0;
///
///   CounterState({required this.step});
/// }
///
/// extension CounterStateExtension on CounterState {
///   bool get isEmpty => count == 0;
/// }
/// ```
final class SimpleProviderState extends AnalysisRule {
  /// The diagnostic: `{0}` is what is wrong, `{1}` how to fix it.
  static const LintCode code = LintCode(
    'simple_provider_state',
    '{0}',
    correctionMessage: '{1}',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  SimpleProviderState()
    : super(
        name: 'simple_provider_state',
        description:
            'A state holds only its variables: final when given to the '
            'constructor, not final when written in place.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the members that break [SimpleProviderState].
final class _Visitor extends SimpleAstVisitor<void> {
  final SimpleProviderState rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final checked = <ClassDeclaration>{};
    for (final provider in ProviderFile.providersOf(node)) {
      final state = provider.stateIn(node);
      if (state != null && checked.add(state)) {
        _checkState(
          state: state,
          name: provider.stateName,
          written: StateWrites.of(
            units: <CompilationUnit>[
              for (final unit in context.allUnits) unit.unit,
            ],
            state: provider.state.element,
          ),
        );
      }
    }
  }

  void _checkState({
    required ClassDeclaration state,
    required String name,
    required Set<String> written,
  }) {
    final members = state.body.members;
    final fromConstructor = <String>{
      for (final member in members)
        if (member is ConstructorDeclaration) ..._fieldsSetBy(member),
    };
    for (final member in members) {
      switch (member) {
        case ConstructorDeclaration():
          break;
        case FieldDeclaration(:final fields) when !member.isStatic:
          for (final variable in fields.variables) {
            _checkField(
              variable: variable,
              isFinal: fields.isFinal,
              isFromConstructor: fromConstructor.contains(variable.name.lexeme),
              isWritten: written.contains(variable.name.lexeme),
            );
          }
        case FieldDeclaration(:final fields):
          rule.reportAtToken(
            fields.variables.first.name,
            arguments: <Object>[
              "'${fields.variables.first.name.lexeme}' is static, and a state only holds the variables of one screen.",
              'Move it to the provider, or to a constant of its own.',
            ],
          );
        case MethodDeclaration(name: final method):
          rule.reportAtToken(
            method,
            arguments: <Object>[
              "'${method.lexeme}' is code in the state, which only holds variables.",
              'Move it to an extension at the bottom of the file: extension on $name for the provider, extension ${name}Extension on $name for the view.',
            ],
          );
        default:
          break;
      }
    }
  }

  void _checkField({
    required VariableDeclaration variable,
    required bool isFinal,
    required bool isFromConstructor,
    required bool isWritten,
  }) {
    final field = variable.name.lexeme;
    if (isFromConstructor && !isFinal && !isWritten) {
      rule.reportAtToken(
        variable.name,
        arguments: <Object>[
          "'$field' is given to the constructor and never changed, so it is final.",
          'Make it final. A value the provider updates, such as one followed from a stream of Services, stays without final.',
        ],
      );
    } else if (!isFromConstructor &&
        isFinal &&
        variable.initializer != null &&
        !_isController(variable) &&
        !_isCollection(variable)) {
      rule.reportAtToken(
        variable.name,
        arguments: <Object>[
          "'$field' has its value written in place, so it is not final.",
          'Remove final: the provider changes it in place.',
        ],
      );
    }
  }

  /// Whether [variable] holds a controller of Flutter, such as a
  /// `TextEditingController`: it is created once with the state and
  /// changes inside, so it stays `final`.
  static bool _isController(VariableDeclaration variable) {
    final type = variable.declaredFragment?.element.type.element;
    return type != null && FlutterElement.isController(type);
  }

  /// Whether [variable] holds a `List`, a `Set` or a `Map`: the provider
  /// changes it in place, with `add` or `[]=`, so it stays `final`.
  static bool _isCollection(VariableDeclaration variable) {
    final type = variable.declaredFragment?.element.type;
    return type != null &&
        (type.isDartCoreList || type.isDartCoreSet || type.isDartCoreMap);
  }

  /// The fields [constructor] sets, through `this.x` or its initializers.
  static List<String> _fieldsSetBy(ConstructorDeclaration constructor) =>
      <String>[
        for (final parameter in constructor.parameters.parameters)
          if (parameter case FieldFormalParameter(:final name)) name.lexeme,
        for (final initializer in constructor.initializers)
          if (initializer case ConstructorFieldInitializer(:final fieldName))
            fieldName.name,
      ];
}
