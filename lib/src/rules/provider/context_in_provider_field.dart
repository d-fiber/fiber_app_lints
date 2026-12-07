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

/// A warning on a `BuildContext` kept in a field of a provider.
///
/// A context belongs to a widget that can leave the screen at any time:
/// kept, it outlives its screen and opens routes or reads a theme that no
/// longer exists. A method of the provider takes it as a parameter, and
/// checks `context.mounted` after an `await`, which
/// `use_build_context_synchronously` asks for.
///
/// Bad, then good:
///
/// ```dart
/// final class AddTaskProvider extends ProviderNotifier<AddTaskState> {
///   BuildContext? _context;
/// }
///
/// Future<void> save(BuildContext context) async {
///   await _tasks.add(title: title, cost: cost);
///   if (context.mounted) context.navigator.pop();
/// }
/// ```
final class ContextInProviderField extends AnalysisRule {
  /// The diagnostic: `{0}` is the field.
  static const LintCode code = LintCode(
    'context_in_provider_field',
    "The provider keeps a BuildContext in '{0}'.",
    correctionMessage:
        'Take the context as a parameter of the method that needs it, and '
        'check context.mounted after an await.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ContextInProviderField()
    : super(
        name: 'context_in_provider_field',
        description: 'A provider takes a BuildContext as a parameter only.',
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

/// Reports the fields that break [ContextInProviderField].
final class _Visitor extends SimpleAstVisitor<void> {
  final ContextInProviderField rule;

  _Visitor({required this.rule});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final kinds = <InterfaceElement>{
      for (final provider in ProviderFile.providersOf(node))
        if (provider.declaration.declaredFragment?.element
            case final element?) ...<InterfaceElement>[
          element,
          for (final type in element.allSupertypes) type.element,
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
      if (element == null ||
          !(kinds.contains(element) || ProviderFile.isProvider(element))) {
        continue;
      }
      for (final member in members) {
        if (member is! FieldDeclaration) continue;
        for (final variable in member.fields.variables) {
          final type = variable.declaredFragment?.element.type;
          if (type != null &&
              _keepsContext(type: type, seen: <TypeParameterElement>{})) {
            rule.reportAtToken(
              variable.name,
              arguments: <Object>[variable.name.lexeme],
            );
          }
        }
      }
    }
  }

  /// Whether a value of [type] keeps a `BuildContext`: the context itself,
  /// a class that implements it, a collection or a record holding one, or a
  /// function that returns one. [seen] stops the bounds of type parameters
  /// that refer to themselves.
  static bool _keepsContext({
    required DartType type,
    required Set<TypeParameterElement> seen,
  }) => switch (type) {
    InterfaceType() =>
      <InterfaceElement>[
            type.element,
            for (final supertype in type.element.allSupertypes)
              supertype.element,
          ].any(
            (element) => FlutterElement.isFlutterClass(
              element: element,
              name: 'BuildContext',
            ),
          ) ||
          type.typeArguments.any(
            (argument) => _keepsContext(type: argument, seen: seen),
          ),
    RecordType() => <RecordTypeField>[
      ...type.positionalFields,
      ...type.namedFields,
    ].any((field) => _keepsContext(type: field.type, seen: seen)),
    FunctionType() => _keepsContext(type: type.returnType, seen: seen),
    TypeParameterType() =>
      seen.add(type.element) && _keepsContext(type: type.bound, seen: seen),
    _ => false,
  };
}
