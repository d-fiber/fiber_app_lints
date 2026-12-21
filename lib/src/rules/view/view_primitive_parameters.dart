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
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a parameter of a view that is not a `String`, an `int`, a
/// `double`, a `num`, a `bool`, an enum, or an extension type on one of
/// them, such as `extension type const TaskId(int value)`.
///
/// A view is a screen the navigation opens, from a link as well as from
/// the code: what it receives fits in a route, such as the id of a task.
/// The provider reads the model itself from `Services` with that id, so
/// the screen always shows the model as it is now, not a copy taken when
/// it was opened.
///
/// Bad, then good:
///
/// ```dart
/// const TaskView({super.key, required this.task});
/// final Task task;
///
/// const TaskView({super.key, required this.taskId});
/// final String taskId;
/// ```
///
/// The `key` of the widget is left alone, and so is a nullable parameter of
/// an allowed type, such as `int?`. A private widget of the file, such as
/// `_Row`, is a part of the view and not a screen: it receives what it
/// needs.
final class ViewPrimitiveParameters extends AnalysisRule {
  /// The diagnostic: `{0}` is the parameter, `{1}` its type.
  static const LintCode code = LintCode(
    'view_primitive_parameters',
    "The view receives '{0}', of type {1}.",
    correctionMessage:
        'Pass a String, an int, a double, a bool, an enum or an extension '
        'type on one of them, such as the id of the model, and let the '
        'provider read the model from Services.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ViewPrimitiveParameters()
    : super(name: 'view_primitive_parameters', description: 'A view receives only Strings, numbers, bools and enums.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addConstructorDeclaration(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the parameters that break [ViewPrimitiveParameters].
final class _Visitor extends SimpleAstVisitor<void> {
  final ViewPrimitiveParameters rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    if (!ViewFile.isView(context.currentUnit?.file.path ?? '') && !ViewFile.isView(context.definingUnit.file.path)) {
      return;
    }
    final owner = node.declaredFragment?.element.enclosingElement;
    if (owner is! InterfaceElement || owner.isPrivate || !_isWidget(owner)) {
      return;
    }
    for (final parameter in node.parameters.parameters) {
      final name = parameter.name;
      final type = parameter.declaredFragment?.element.type;
      if (name == null || type == null || type is InvalidType || _isAllowed(type)) {
        continue;
      }
      rule.reportAtToken(name, arguments: <Object>[name.lexeme, type.getDisplayString()]);
    }
  }

  static bool _isWidget(InterfaceElement element) =>
      element.allSupertypes.any((type) => FlutterElement.isFlutterClass(element: type.element, name: 'Widget'));

  static bool _isAllowed(DartType type) =>
      type.isDartCoreString ||
      type.isDartCoreInt ||
      type.isDartCoreDouble ||
      type.isDartCoreNum ||
      type.isDartCoreBool ||
      (type is InterfaceType &&
          (type.element is EnumElement ||
              FlutterElement.isFlutterClass(element: type.element, name: 'Key') ||
              _isPrimitiveExtensionType(type.element)));

  /// Whether [element] is an extension type on an allowed type, such as
  /// `extension type const TaskId(int value) implements int`: an id of the
  /// model, typed so it is not mixed with another one.
  static bool _isPrimitiveExtensionType(InterfaceElement element) =>
      element is ExtensionTypeElement && _isAllowed(element.representation.type);
}
