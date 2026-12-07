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

/// A warning on a field of a state that holds something other than data:
/// a `BuildContext`, a `Stream`, a `Future`, a subscription, a timer, a
/// `Completer` or a function.
///
/// A state is what the screen shows: numbers, texts, enums, the models of
/// the services and the controllers of its fields. A test builds one and
/// compares it, without Flutter. What the provider follows or waits for
/// stays in the provider, which writes the result in the state. A widget,
/// a color or an icon is left to `widget_in_provider`, since it does not
/// belong in the provider either.
///
/// Bad, then good:
///
/// ```dart
/// final class TasksState {
///   Stream<List<Task>> tasks;
/// }
///
/// final class TasksState {
///   List<Task> tasks;
/// }
///
/// // TasksProvider follows Services.tasks.task.tasks and writes
/// // state.tasks on each list.
/// ```
final class StateHoldsData extends AnalysisRule {
  /// The diagnostic: `{0}` is the field, `{1}` what it holds.
  static const LintCode code = LintCode(
    'state_holds_data',
    "The state holds a {1} in '{0}'.",
    correctionMessage:
        'Keep it in the provider, and write in the state the data it gives: '
        'a primitive, an enum, a model of the services or a controller.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The classes of Dart a state does not hold, by their name.
  static const Set<String> notData = <String>{
    'Stream',
    'Future',
    'FutureOr',
    'StreamSubscription',
    'StreamController',
    'Timer',
    'Completer',
  };

  /// The rule, as the plugin registers it.
  StateHoldsData()
    : super(
        name: 'state_holds_data',
        description:
            'A state holds data and controllers, never a context or a '
            'stream.',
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

  /// What [type] is when it is not data, such as `Stream`, or `null`.
  static String? notDataIn(DartType type) =>
      _notDataIn(type: type, seen: <TypeParameterElement>{});

  /// [notDataIn], where [seen] stops the bounds of type parameters that
  /// refer to themselves, such as `T extends Comparable<T>`.
  static String? _notDataIn({
    required DartType type,
    required Set<TypeParameterElement> seen,
  }) {
    if (type is FunctionType || type.isDartCoreFunction) return 'function';
    if (type is TypeParameterType) {
      return seen.add(type.element)
          ? _notDataIn(type: type.bound, seen: seen)
          : null;
    }
    if (type is RecordType) {
      for (final field in <RecordTypeField>[
        ...type.positionalFields,
        ...type.namedFields,
      ]) {
        final inside = _notDataIn(type: field.type, seen: seen);
        if (inside != null) return inside;
      }
      return null;
    }
    if (type is! InterfaceType) return null;
    final element = type.element;
    final kinds = <InterfaceElement>[
      element,
      for (final supertype in element.allSupertypes) supertype.element,
    ];
    if (kinds.any(
      (kind) =>
          FlutterElement.isFlutterClass(element: kind, name: 'BuildContext'),
    )) {
      return 'BuildContext';
    }
    for (final kind in kinds) {
      final name = kind.name ?? '';
      if (notData.contains(name) && kind.library.uri.isScheme('dart')) {
        return name;
      }
    }
    for (final argument in type.typeArguments) {
      final inside = _notDataIn(type: argument, seen: seen);
      if (inside != null) return inside;
    }
    return null;
  }
}

/// Reports the fields that break [StateHoldsData].
final class _Visitor extends SimpleAstVisitor<void> {
  final StateHoldsData rule;

  _Visitor({required this.rule});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    if (node.declaredFragment?.source.fullName.endsWith('.g.dart') ?? false) {
      return;
    }
    final states = <InterfaceElement>{
      for (final provider in ProviderFile.providersOf(node))
        if (!ProviderFile.isFramework(
          provider.state.element,
        )) ...<InterfaceElement>[
          provider.state.element,
          for (final type in provider.state.element.allSupertypes) type.element,
        ],
    };
    for (final declaration in node.declarations) {
      final element = switch (declaration) {
        ClassDeclaration() => declaration.declaredFragment?.element,
        MixinDeclaration() => declaration.declaredFragment?.element,
        _ => null,
      };
      final members = switch (declaration) {
        ClassDeclaration() => declaration.body.members,
        MixinDeclaration() => declaration.body.members,
        _ => const <ClassMember>[],
      };
      if (element == null || !states.contains(element)) continue;
      for (final member in members) {
        if (member is! FieldDeclaration || member.isStatic) continue;
        for (final variable in member.fields.variables) {
          final type = variable.declaredFragment?.element.type;
          final held = type == null ? null : StateHoldsData.notDataIn(type);
          if (held != null) {
            rule.reportAtToken(
              variable.name,
              arguments: <Object>[variable.name.lexeme, held],
            );
          }
        }
      }
    }
  }
}
