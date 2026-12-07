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
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:path/path.dart' as p;

/// A warning on an enum or a class of the app that a state uses, declared
/// in its own file or below the state: it is declared in the file of the
/// provider, above the state.
///
/// What a screen holds is then read top to bottom in one file: the types
/// the state needs, the state, the provider that changes it. Types of the
/// services, of Flutter or of Fiber are not reported, and neither is a type
/// declared in the file of another provider, which two screens share, or a
/// type generated in a `.g.dart` file, such as the `Language` of the
/// strings.
///
/// Bad, then good:
///
/// ```text
/// lib/src/features/tasks/add_task/add_task_error.dart     AddTaskError
/// lib/src/features/tasks/add_task/add_task_provider.dart  AddTaskState, AddTaskProvider
///
/// lib/src/features/tasks/add_task/add_task_provider.dart  AddTaskError, then
///                                            AddTaskState, then
///                                            AddTaskProvider
/// ```
final class StateTypesInProviderFile extends AnalysisRule {
  /// The diagnostic: `{0}` is the type, `{1}` the state, `{2}` where to
  /// move the type.
  static const LintCode code = LintCode(
    'state_types_in_provider_file',
    "'{0}' is used by '{1}' but declared {2}.",
    correctionMessage:
        "Declare '{0}' in the file of the provider, above '{1}'.",
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  StateTypesInProviderFile()
    : super(
        name: 'state_types_in_provider_file',
        description:
            'An enum or a class a state uses is declared in the file of its '
            'provider, above the state.',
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

/// Reports the types that break [StateTypesInProviderFile].
final class _Visitor extends SimpleAstVisitor<void> {
  final StateTypesInProviderFile rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final library = context.libraryElement;
    if (library == null) return;
    for (final provider in ProviderFile.providersOf(node)) {
      final state = provider.stateIn(node);
      if (state == null) continue;
      for (final member in state.body.members) {
        if (member is FieldDeclaration) {
          _checkField(
            field: member,
            state: state,
            unit: node,
            library: library,
          );
        }
      }
    }
  }

  void _checkField({
    required FieldDeclaration field,
    required ClassDeclaration state,
    required CompilationUnit unit,
    required LibraryElement library,
  }) {
    final stateName = state.namePart.typeName.lexeme;
    for (final variable in field.fields.variables) {
      final type = variable.declaredFragment?.element.type;
      if (type == null) continue;
      final reported = <Element>{};
      for (final element in _appTypesOf(type: type, library: library)) {
        if (!reported.add(element)) continue;
        final where = _misplaced(element: element, state: state, unit: unit);
        if (where == null) continue;
        final annotation = field.fields.type;
        rule.reportAtOffset(
          annotation?.offset ?? variable.name.offset,
          annotation?.length ?? variable.name.length,
          arguments: <Object>[element.name ?? '', stateName, where],
        );
      }
    }
  }

  /// Where [element] is declared when that place is wrong, or `null` when
  /// it is above [state] in [unit] or in the file of another provider.
  String? _misplaced({
    required Element element,
    required ClassDeclaration state,
    required CompilationUnit unit,
  }) {
    for (final member in unit.declarations) {
      final declared = switch (member) {
        ClassDeclaration() => member.declaredFragment?.element,
        EnumDeclaration() => member.declaredFragment?.element,
        _ => null,
      };
      if (declared == element && member == state) return null;
      if (declared == element) {
        return member.offset < state.offset ? null : 'below it';
      }
    }
    final path = element.firstFragment.libraryFragment?.source.fullName ?? '';
    final name = p.basename(path);
    if (name.endsWith(ProviderFile.suffix) || name.endsWith('.g.dart')) {
      return null;
    }
    return 'in ${p.basename(path)}';
  }

  /// The enums and classes of the app's own package that [type] names,
  /// its type arguments included.
  static Iterable<Element> _appTypesOf({
    required DartType type,
    required LibraryElement library,
  }) sync* {
    if (type is RecordType) {
      for (final field in <RecordTypeField>[
        ...type.positionalFields,
        ...type.namedFields,
      ]) {
        yield* _appTypesOf(type: field.type, library: library);
      }
      return;
    }
    if (type is FunctionType) {
      yield* _appTypesOf(type: type.returnType, library: library);
      for (final parameter in type.formalParameters) {
        yield* _appTypesOf(type: parameter.type, library: library);
      }
      return;
    }
    if (type is! InterfaceType) return;
    final element = type.element;
    final own = library.uri.pathSegments.firstOrNull;
    final uri = element.library.uri;
    if (uri.scheme == 'package' &&
        uri.pathSegments.firstOrNull == own &&
        (element is EnumElement || element is ClassElement) &&
        !ProviderFile.isProvider(element)) {
      yield element;
    }
    for (final argument in type.typeArguments) {
      yield* _appTypesOf(type: argument, library: library);
    }
  }
}
