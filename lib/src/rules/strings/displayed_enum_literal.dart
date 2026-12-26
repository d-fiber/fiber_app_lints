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

import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/text/displayed_text.dart';
import 'package:fiber_app_lints/src/rules/base/file_scope.dart';
import 'package:fiber_app_lints/src/rules/base/scoped_rule.dart';
import 'package:fiber_lint/rule_kit.dart';

/// A warning on a value of an enum shown to the user as it is written in
/// the code: its `name`, its `toString()`, the enum in an interpolation, or
/// a `String` field of the enum.
///
/// The name of a value is a word for the code, in English and in camelCase:
/// `inProgress` reaches the screen untranslated, and renaming the value
/// changes the screen. The text comes from `strings.csv`, one row for each
/// value:
///
/// ```dart
/// Text(status.name)
///
/// Text(switch (status) {
///   TaskStatus.todo => S.tasks.todo,
///   TaskStatus.inProgress => S.tasks.inProgress,
/// })
/// ```
///
/// A value is shown when it reaches a text of a widget, such as the `data`
/// of `Text` or a `tooltip`, or a `String` getter of the extension of a
/// state, which the view shows, such as `List<String> get cityNames`. The
/// other uses are not reported: a key, an id, a log, an Analytika event, a
/// comparison, or a call to a service. Only the enums of the project are
/// read: those of the app and of its `services` package. An enum of
/// another package, such as the model of a tool that shows the names of
/// its API as code, is not.
final class DisplayedEnumLiteral extends ScopedRule {
  /// The diagnostic: `{0}` is the expression shown.
  static const LintCode code = LintCode(
    'displayed_enum_literal',
    "'{0}' shows a value of an enum as it is written in the code.",
    correctionMessage: 'Show a row of strings.csv for each value, with a switch on the enum.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  DisplayedEnumLiteral()
    : super(
        code: code,
        scope: FileScope.outsideTests,
        description: 'The texts of the values of an enum come from strings.csv.',
      );

  @override
  void registerIn({required RuleVisitorRegistry registry, required RuleContext context}) {
    final uri = context.libraryElement?.uri;
    final package = uri != null && uri.scheme == 'package' && uri.pathSegments.isNotEmpty
        ? uri.pathSegments.first
        : null;
    final visitor = _Visitor(rule: this, context: context, package: package);
    registry
      ..addPrefixedIdentifier(this, visitor)
      ..addPropertyAccess(this, visitor)
      ..addMethodInvocation(this, visitor)
      ..addInterpolationExpression(this, visitor);
  }

  /// Whether [element], read on a value of an enum, gives a text written in
  /// the code: the `name` of `dart:core`, or a `String` field of the enum.
  /// A getter that computes its text, such as one that switches to the
  /// rows of `strings.csv`, is not.
  static bool isLiteralText(Element? element) {
    if (element is! GetterElement) return false;
    final owner = element.enclosingElement;
    if (owner is ExtensionElement) {
      return element.name == 'name' && owner.name == 'EnumName' && (owner.library.uri.toString() == 'dart:core');
    }
    return owner is EnumElement && element.isOriginVariable && element.returnType.isDartCoreString && !element.isStatic;
  }

  /// Whether [type] is an enum of the project: declared by the package
  /// [package] being analyzed, or by its `services` package. The enums of
  /// another package, such as the model of a tool, name its API, which
  /// the tool may show as code.
  static bool isOfTheProject({required DartType? type, required String? package}) {
    if (type is! InterfaceType || type.element is! EnumElement) return false;
    final uri = type.element.library.uri;
    if (uri.scheme != 'package' || uri.pathSegments.isEmpty) return uri.scheme == 'file';
    final owner = uri.pathSegments.first;
    return owner == package || owner == 'services';
  }

  /// Whether [value], a `String` of an enum, reaches the screen.
  static bool isShown(Expression value) {
    var expression = value;
    while (true) {
      final parent = expression.parent;
      if (parent is NamedArgument) return _isTextArgument(parent);
      if (parent is ArgumentList) return _isTextArgument(expression);
      if (parent is InterpolationExpression) {
        expression = parent.parent! as StringInterpolation;
      } else if (parent is SwitchExpressionCase && parent.expression == expression) {
        expression = parent.parent! as SwitchExpression;
      } else if (parent is ListLiteral) {
        expression = parent;
      } else if (parent is MethodInvocation && parent.target == expression) {
        final name = parent.methodName.name;
        if (!(parent.staticType?.isDartCoreString ?? false) && name != 'toList' && name != 'toUpperCase') return false;
        expression = parent;
      } else if (parent is ParenthesizedExpression ||
          (parent is ConditionalExpression && parent.condition != expression) ||
          (parent is BinaryExpression &&
              (parent.operator.lexeme == '??' ||
                  (parent.operator.lexeme == '+' && (parent.staticType?.isDartCoreString ?? false))))) {
        expression = parent! as Expression;
      } else if (parent is ExpressionFunctionBody || parent is ReturnStatement) {
        final body = parent is ExpressionFunctionBody ? parent : parent?.thisOrAncestorOfType<FunctionBody>();
        final function = body?.parent;
        if (function is FunctionExpression) {
          final mapped = _mappedBy(function);
          if (mapped != null) {
            expression = mapped;
            continue;
          }
          final argument = function.parent;
          final parameter = argument is Argument ? argument.correspondingParameter : null;
          return parameter != null && DisplayedText.isTextCallback(parameter);
        }
        return function is MethodDeclaration && _isViewText(function);
      } else {
        return false;
      }
    }
  }

  /// The `map` call that [function] is given to, as in
  /// `values.map((city) => city.name)`, or `null`.
  static MethodInvocation? _mappedBy(FunctionExpression function) {
    final list = function.parent;
    final call = list?.parent;
    if (list is! ArgumentList || call is! MethodInvocation || call.methodName.name != 'map') return null;
    return call;
  }

  static bool _isTextArgument(Argument argument) {
    final parameter = argument.correspondingParameter;
    return parameter != null && DisplayedText.isTextParameter(parameter);
  }

  /// Whether [method] is a getter or a method of the public extension of
  /// the state of a provider, which prepares the texts of its view, that
  /// gives a `String` or a list of them, and is not named after a key.
  static bool _isViewText(MethodDeclaration method) {
    final extension = method.parent?.parent;
    final unit = extension?.parent;
    if (extension is! ExtensionDeclaration || unit is! CompilationUnit || method.isStatic) return false;
    final name = extension.name?.lexeme;
    final on = extension.onClause?.extendedType.type;
    if (name == null || name.startsWith('_') || on is! InterfaceType) return false;
    if (!ProviderFile.providersOf(unit).any((provider) => provider.state.element == on.element)) return false;
    if (DisplayedText.isNameForTheCode(method.name.lexeme)) return false;
    final type = method.declaredFragment?.element.returnType;
    if (type is! InterfaceType) return false;
    if (type.isDartCoreString) return true;
    return (type.isDartCoreList || type.isDartCoreIterable) && type.typeArguments.first.isDartCoreString;
  }
}

/// Reports the values that break [DisplayedEnumLiteral].
final class _Visitor extends RuleVisitor<DisplayedEnumLiteral> {
  /// The package being analyzed.
  final String? package;

  _Visitor({required super.rule, required super.context, required this.package});

  bool _isEnum(DartType? type) => DisplayedEnumLiteral.isOfTheProject(type: type, package: package);

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (!_isEnum(node.prefix.staticType)) return;
    _check(node: node, element: node.identifier.element);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (!_isEnum(node.realTarget.staticType)) return;
    _check(node: node, element: node.propertyName.element);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != 'toString' || node.argumentList.arguments.isNotEmpty) return;
    if (!_isEnum(node.realTarget?.staticType)) return;
    if (DisplayedEnumLiteral.isShown(node)) rule.reportAtNode(node, arguments: <Object>[node.toSource()]);
  }

  @override
  void visitInterpolationExpression(InterpolationExpression node) {
    if (!_isEnum(node.expression.staticType)) return;
    final interpolation = node.parent;
    if (interpolation is StringInterpolation && DisplayedEnumLiteral.isShown(interpolation)) {
      rule.reportAtNode(node, arguments: <Object>[node.toSource()]);
    }
  }

  void _check({required Expression node, required Element? element}) {
    if (!DisplayedEnumLiteral.isLiteralText(element)) return;
    if (DisplayedEnumLiteral.isShown(node)) rule.reportAtNode(node, arguments: <Object>[node.toSource()]);
  }
}
