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
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a method, a getter or a function of a view other than
/// `build`: what a button does, a check or a text to compute is a method
/// of the provider, which the view calls.
///
/// The view then only builds widgets, and every step of the screen is in
/// the provider, where its tests reach it without a widget. A method that
/// navigates takes the `BuildContext` of the view.
///
/// Bad, then good:
///
/// ```dart
/// // add_task_view.dart
/// onPressed: () => _save(context: context, provider: provider),
///
/// Future<void> _save({
///   required BuildContext context,
///   required AddTaskProvider provider,
/// }) async {
///   final router = context.navigator;
///   if (await provider.save()) {
///     router.pop();
///   }
/// }
///
/// // add_task_provider.dart
/// Future<void> save(BuildContext context) async {
///   ...
///   await _tasks.add(title: state._title, cost: cost);
///   if (context.mounted) {
///     context.navigator.pop();
///   }
/// }
///
/// // add_task_view.dart
/// onPressed: () => provider.save(context),
/// ```
///
/// What Flutter asks a widget to override, marked `@override`, is left
/// alone. A function declared inside `build`, and the members of a mixin,
/// an extension or an enum of the file, are methods of the view too.
final class ViewWithoutMethods extends AnalysisRule {
  /// The diagnostic: `{0}` is the method.
  static const LintCode code = LintCode(
    'view_without_methods',
    "The view declares '{0}'.",
    correctionMessage:
        "Move '{0}' to the provider and call it from the view, with the "
        'context when it navigates.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ViewWithoutMethods()
    : super(
        name: 'view_without_methods',
        description:
            'A view declares only build: its methods belong to the provider.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    final visitor = _Visitor(rule: this, context: context);
    registry
      ..addCompilationUnit(this, visitor)
      ..addFunctionDeclarationStatement(this, visitor);
  }
}

/// Reports the methods that break [ViewWithoutMethods].
final class _Visitor extends SimpleAstVisitor<void> {
  final ViewWithoutMethods rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    if (!_isView()) return;
    for (final declaration in node.declarations) {
      final members = switch (declaration) {
        FunctionDeclaration() => <ClassMember>[],
        ClassDeclaration(:final body) => body.members,
        MixinDeclaration(:final body) => body.members,
        ExtensionDeclaration(:final body) => body.members,
        ExtensionTypeDeclaration(:final body) => body.members,
        EnumDeclaration(:final body) => body.members,
        _ => <ClassMember>[],
      };
      if (declaration is FunctionDeclaration) {
        _report(declaration.name);
      }
      for (final member in members) {
        if (member is MethodDeclaration && !_overrides(member)) {
          _report(member.name);
        }
      }
    }
  }

  @override
  void visitFunctionDeclarationStatement(FunctionDeclarationStatement node) {
    if (_isView()) {
      _report(node.functionDeclaration.name);
    }
  }

  /// Whether the unit visited is a view, or a part of one.
  bool _isView() =>
      ViewFile.isView(context.currentUnit?.file.path ?? '') ||
      ViewFile.isView(context.definingUnit.file.path);

  void _report(Token name) =>
      rule.reportAtToken(name, arguments: <Object>[name.lexeme]);

  /// Whether [method] is marked `@override` and a supertype of its class
  /// declares a member of its name, which Flutter or Dart asks for.
  static bool _overrides(MethodDeclaration method) {
    final owner = method.declaredFragment?.element.enclosingElement;
    if (owner is! InterfaceElement ||
        !method.metadata.any(
          (annotation) => annotation.elementAnnotation?.isOverride ?? false,
        )) {
      return false;
    }
    final name = method.name.lexeme;
    return owner.allSupertypes.any(
      (type) => method.isGetter
          ? type.getGetter(name) != null
          : method.isSetter
          ? type.getSetter(name) != null
          : type.getMethod(name) != null,
    );
  }
}
