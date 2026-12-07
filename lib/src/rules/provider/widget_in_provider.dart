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
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/rules/provider/state_holds_data.dart';
import 'package:path/path.dart' as p;

/// A warning on a member of a provider or of its state whose type is about
/// how the screen looks: a widget, a `Color`, an `IconData`, a
/// `TextStyle`, a `Decoration`, an `EdgeInsetsGeometry`, a
/// `BorderRadiusGeometry`, a `Gradient`, an `ImageProvider` or an
/// `InlineSpan`, alone or inside another type such as `List<Widget>`.
///
/// The provider and its state say what the screen shows, and a test reads
/// them without Flutter. How it looks belongs to the view, or to the
/// public `<State>Extension`, whose getters turn the state into what the
/// view draws:
///
/// ```dart
/// // Reported
/// final class TaskState {
///   Color doneColor = Colors.green;
/// }
///
/// // Expected
/// final class TaskState {
///   bool isDone = false;
/// }
///
/// extension TaskStateExtension on TaskState {
///   Color get doneColor => isDone ? Colors.green : Colors.grey;
/// }
/// ```
///
/// Fields, getters, setters and methods are all read, static ones too,
/// with those of the mixins of the provider and of the private extensions
/// of the state, which the view cannot read. A
/// field of the state that `state_holds_data` already reports, such as a
/// `Stream<Widget>`, is left to it.
final class WidgetInProvider extends AnalysisRule {
  /// The diagnostic: `{0}` is the member, `{1}` what it gives and `{2}` the
  /// extension of the state.
  static const LintCode code = LintCode(
    'widget_in_provider',
    "'{0}' gives a {1} from the provider.",
    correctionMessage:
        'Give the value it depends on, and return the {1} from a getter of '
        '{2}.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  WidgetInProvider()
    : super(
        name: 'widget_in_provider',
        description:
            'A provider and its state never give a widget, a color or an '
            'icon: only the extension of the state does.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    if (!p
        .basename(context.definingUnit.file.path)
        .endsWith(ProviderFile.suffix)) {
      return;
    }
    registry.addCompilationUnit(this, _Visitor(rule: this));
  }

  /// What [type] gives to a screen, `widget` or a class such as `Color`,
  /// itself or inside its type arguments, or `null`.
  static String? lookIn(DartType type) =>
      _lookIn(type: type, seen: <TypeParameterElement>{});

  /// [lookIn], where [seen] stops the bounds of type parameters that refer
  /// to themselves, such as `T extends Comparable<T>`.
  static String? _lookIn({
    required DartType type,
    required Set<TypeParameterElement> seen,
  }) {
    if (type is FunctionType) return _lookIn(type: type.returnType, seen: seen);
    if (type is TypeParameterType) {
      return seen.add(type.element)
          ? _lookIn(type: type.bound, seen: seen)
          : null;
    }
    final inside = switch (type) {
      InterfaceType() => type.typeArguments,
      RecordType() => <DartType>[
        for (final field in type.positionalFields) field.type,
        for (final field in type.namedFields) field.type,
      ],
      _ => const <DartType>[],
    };
    if (type is InterfaceType) {
      final look = FlutterElement.lookOf(type.element);
      if (look != null) return look;
    }
    for (final argument in inside) {
      final look = _lookIn(type: argument, seen: seen);
      if (look != null) return look;
    }
    return null;
  }
}

/// Reports the members that break [WidgetInProvider].
final class _Visitor extends SimpleAstVisitor<void> {
  final WidgetInProvider rule;

  _Visitor({required this.rule});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    for (final provider in ProviderFile.providersOf(node)) {
      final extension = '${provider.stateName}Extension';
      final provided = provider.declaration.declaredFragment?.element;
      final states = ProviderFile.isFramework(provider.state.element)
          ? const <InterfaceElement>{}
          : <InterfaceElement>{
              provider.state.element,
              for (final type in provider.state.element.allSupertypes)
                type.element,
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
        if (declaration is ExtensionDeclaration) {
          final extended = declaration.declaredFragment?.element.extendedType;
          final name = declaration.name?.lexeme;
          if (states.contains(extended?.element) &&
              (name == null || name.startsWith('_'))) {
            for (final member in declaration.body.members) {
              _check(member, isState: false, extension: extension);
            }
          }
          continue;
        }
        final isState = states.contains(element);
        if (element == null ||
            !(isState ||
                element == provided ||
                _isProviderMixin(element, provider: provided))) {
          continue;
        }
        for (final member in members) {
          _check(member, isState: isState, extension: extension);
        }
      }
    }
  }

  /// Whether [element] is a mixin of providers: one on `ProviderNotifier`,
  /// or one [provider] mixes in.
  static bool _isProviderMixin(
    InterfaceElement element, {
    required InterfaceElement? provider,
  }) =>
      element is MixinElement &&
      (element.superclassConstraints.any(
            (type) =>
                type.element.name == 'ProviderNotifier' &&
                ProviderFile.isFramework(type.element),
          ) ||
          (provider?.allSupertypes.any((type) => type.element == element) ??
              false));

  void _check(
    ClassMember member, {
    required bool isState,
    required String extension,
  }) {
    if (member is FieldDeclaration) {
      for (final variable in member.fields.variables) {
        final type = variable.declaredFragment?.element.type;
        if (type == null ||
            (isState &&
                !member.isStatic &&
                StateHoldsData.notDataIn(type) != null)) {
          continue;
        }
        _report(variable.name, type: type, extension: extension);
      }
      return;
    }
    if (member is! MethodDeclaration) return;
    final element = member.declaredFragment?.element;
    final type = switch (element) {
      SetterElement() => element.formalParameters.firstOrNull?.type,
      ExecutableElement() => element.returnType,
      _ => null,
    };
    if (type != null) {
      _report(member.name, type: type, extension: extension);
    }
  }

  void _report(
    Token name, {
    required DartType type,
    required String extension,
  }) {
    final look = WidgetInProvider.lookIn(type);
    if (look != null) {
      rule.reportAtToken(
        name,
        arguments: <Object>[name.lexeme, look, extension],
      );
    }
  }
}
