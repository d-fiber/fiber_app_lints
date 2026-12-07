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
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';

/// A warning on a member of a provider written out of order.
///
/// Every provider reads the same way, top to bottom:
///
/// 1. the fields, the services it reads first;
/// 2. the constructor;
/// 3. the hooks it overrides, such as `initState` and `dispose`;
/// 4. the public getters;
/// 5. the public methods, what the view calls;
/// 6. the private getters and methods.
///
/// Bad, then good:
///
/// ```dart
/// final class TasksProvider extends ProviderNotifier<TasksState> {
///   void _refresh() {}
///   Future<void> save(BuildContext context) async {}
///   TasksProvider() : super(TasksState());
/// }
///
/// final class TasksProvider extends ProviderNotifier<TasksState> {
///   TasksProvider() : super(TasksState());
///   Future<void> save(BuildContext context) async {}
///   void _refresh() {}
/// }
/// ```
final class ProviderMemberOrder extends AnalysisRule {
  /// The diagnostic: `{0}` is the member, `{1}` its place, `{2}` the place
  /// written before it.
  static const LintCode code = LintCode(
    'provider_member_order',
    "'{0}' is {1}, written after {2}.",
    correctionMessage:
        'Order the provider: fields, constructor, hooks, public getters, '
        'public methods, private members.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The places of the members, in their order.
  static const List<String> places = <String>[
    'a field',
    'a constructor',
    'a hook',
    'a public getter or setter',
    'a public method',
    'a private member',
  ];

  /// The rule, as the plugin registers it.
  ProviderMemberOrder()
    : super(
        name: 'provider_member_order',
        description:
            'A provider holds its fields, constructor, hooks, public '
            'getters, public methods and private members, in that order.',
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

  /// The place of [member] in [places].
  static int placeOf(ClassMember member) => switch (member) {
    FieldDeclaration() => 0,
    ConstructorDeclaration() || PrimaryConstructorBody() => 1,
    MethodDeclaration() when _overrides(member) => 2,
    MethodDeclaration() when member.name.lexeme.startsWith('_') => 5,
    MethodDeclaration() when member.isGetter || member.isSetter => 3,
    _ => 4,
  };

  /// Whether [method] overrides a member of a class above it, written with
  /// `@override`, through a prefix or not, or without it.
  static bool _overrides(MethodDeclaration method) {
    if (method.metadata.any(
      (note) => note.elementAnnotation?.isOverride ?? false,
    )) {
      return true;
    }
    final element = method.declaredFragment?.element;
    final owner = element?.enclosingElement;
    final name = element == null ? null : Name.forElement(element);
    return !method.isStatic &&
        owner is InterfaceElement &&
        name != null &&
        owner.getInheritedMember(name) != null;
  }
}

/// Reports the members that break [ProviderMemberOrder].
final class _Visitor extends SimpleAstVisitor<void> {
  final ProviderMemberOrder rule;

  _Visitor({required this.rule});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    for (final declaration in node.declarations) {
      final element = declaration is ClassDeclaration
          ? declaration.declaredFragment?.element
          : null;
      if (declaration is! ClassDeclaration ||
          element == null ||
          !ProviderFile.isProvider(element)) {
        continue;
      }
      _check(declaration);
    }
  }

  /// Reports the members of [provider] written after a later place.
  void _check(ClassDeclaration provider) {
    final name = provider.namePart.typeName.lexeme;
    {
      var highest = 0;
      for (final member in provider.body.members) {
        final place = ProviderMemberOrder.placeOf(member);
        if (place < highest) {
          final arguments = <Object>[
            '',
            ProviderMemberOrder.places[place],
            ProviderMemberOrder.places[highest],
          ];
          switch (member) {
            case MethodDeclaration():
              arguments[0] = member.name.lexeme;
              rule.reportAtToken(member.name, arguments: arguments);
            case FieldDeclaration():
              final name = member.fields.variables.first.name;
              arguments[0] = name.lexeme;
              rule.reportAtToken(name, arguments: arguments);
            case ConstructorDeclaration():
              final first =
                  member.typeName?.token ??
                  member.newKeyword ??
                  member.factoryKeyword ??
                  member.firstTokenAfterCommentAndMetadata;
              final last = member.name ?? first;
              final named = member.name?.lexeme;
              arguments[0] = named == null ? name : '$name.$named';
              rule.reportAtOffset(
                first.offset,
                last.end - first.offset,
                arguments: arguments,
              );
            case PrimaryConstructorBody():
              arguments[0] = name;
              rule.reportAtToken(member.beginToken, arguments: arguments);
          }
          continue;
        }
        highest = place;
      }
    }
  }
}
