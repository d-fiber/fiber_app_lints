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
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/format/formatted_value.dart';
import 'package:fiber_app_lints/src/rules/base/file_scope.dart';
import 'package:fiber_app_lints/src/rules/base/scoped_rule.dart';
import 'package:fiber_lint/fiber_lint.dart';

/// A warning on a price, a date, a duration or a decimal number written
/// into a string by hand: `Format` writes them in the language of the user.
///
/// `Format` places the symbol, the separators and the order of the day and
/// the month as the language expects, so `12,50 €` in French and `€12.50`
/// in English come from the same line.
///
/// Bad, then good:
///
/// ```dart
/// Text('${price.amount} €')
/// Text('${date.day}/${date.month}')
/// Text(ratio.toStringAsFixed(2))
///
/// Text(Format.currency.format(money: price))
/// Text(Format.date.dayMonth(date))
/// Text(Format.number.decimal(value: ratio, digits: 2))
/// ```
///
/// A log is read by the developer, not the user, so what a `log` call
/// writes stays as it is, whether a message of a `@Log` group or,
/// in a service, `log.info`:
///
/// ```dart
/// log.sync.done(at: date.toIso8601String());
/// ```
///
/// A message can also take the value itself, such as a `DateTime`, as a
/// typed parameter: the entry then keeps it in its data, in UTC, with no
/// formatting at the call site:
///
/// ```dart
/// log.sync.done(at: date);
/// ```
final class UseFormat extends ScopedRule {
  /// The diagnostic: `{0}` is the kind of value, `{1}` the formatter.
  static const LintCode code = LintCode(
    'use_format',
    'This {0} is formatted by hand.',
    correctionMessage: 'Use {1}.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UseFormat()
    : super(
        code: code,
        scope: FileScope.outsideTests,
        description: 'Prices, dates, durations and decimals are written with Format.',
      );

  @override
  void registerIn(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(rule: this, context: context);
    registry
      ..addStringInterpolation(this, visitor)
      ..addMethodInvocation(this, visitor);
  }
}

/// Reports the strings and the calls that break [UseFormat].
final class _Visitor extends RuleVisitor<UseFormat> {
  _Visitor({required super.rule, required super.context});

  @override
  void visitStringInterpolation(StringInterpolation node) {
    for (final element in node.elements) {
      if (element is! InterpolationExpression) continue;
      final value = FormattedValue.of(element.expression);
      if (value != null) {
        _report(node: node, value: value);
        return;
      }
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (!FormattedValue.writers.contains(node.methodName.name) || _isWrittenByAnOuterOne(node)) {
      return;
    }
    final value = FormattedValue.of(node);
    if (value != null) {
      _report(node: node, value: value);
    }
  }

  /// Whether [node] is a part of a string or of a call reported as a whole:
  /// `'${ratio.toStringAsFixed(2)} %'` or `date.toString().toString()`.
  static bool _isWrittenByAnOuterOne(MethodInvocation node) {
    final parent = node.parent;
    if (parent is MethodInvocation &&
        parent.target == node &&
        FormattedValue.writers.contains(parent.methodName.name)) {
      return true;
    }
    final interpolation = node.thisOrAncestorOfType<InterpolationExpression>();
    return interpolation != null && FormattedValue.of(interpolation.expression) != null;
  }

  void _report({required AstNode node, required FormattedValue value}) {
    if (_isLogged(node) || _isEditedText(node)) return;
    rule.reportAtNode(node, arguments: <Object>[value.kind, value.formatter]);
  }

  /// Whether [node] is the text a user then edits: the `text` of a
  /// `TextEditingController` or of a `TextEditingValue`, a text written to
  /// `controller.text`, or the `initialValue` of a field. The user types it
  /// back, so it is written the way it is parsed, not formatted for reading.
  ///
  /// ```dart
  /// TextEditingController(text: '${initial.inMinutes}')
  /// ```
  static bool _isEditedText(AstNode node) {
    for (var parent = node.parent; parent != null; parent = parent.parent) {
      if (parent is NamedArgument) {
        final name = parent.name.lexeme;
        final call = parent.parent?.parent;
        if (name == 'initialValue') return true;
        return name == 'text' && call is InstanceCreationExpression && _isEditingText(call.staticType?.element);
      }
      if (parent is AssignmentExpression) {
        final target = parent.writeElement;
        return target is SetterElement && target.name == 'text' && _isEditingText(target.enclosingElement);
      }
      if (parent is FunctionBody || parent is Declaration || parent is ArgumentList) return false;
    }
    return false;
  }

  /// Whether [element] is `TextEditingController` or `TextEditingValue`, or
  /// a subclass of them.
  static bool _isEditingText(Element? element) {
    if (element is! InterfaceElement) return false;
    const names = <String>{'TextEditingController', 'TextEditingValue'};
    return names.contains(element.name) || element.allSupertypes.any((type) => names.contains(type.element.name));
  }

  /// Whether [node] is a part of what a `log` call writes, such as
  /// `log.sync.done(at: '...')` or `log.info(message: '...')`: a log is for
  /// the developer.
  static bool _isLogged(AstNode node) {
    for (var parent = node.parent; parent != null; parent = parent.parent) {
      if (parent is MethodInvocation && _isLog(parent.methodName.element)) {
        return true;
      }
      if (parent is FunctionBody || parent is Declaration) return false;
    }
    return false;
  }

  /// Whether [method] writes a log: a method of `LogWriter` or of
  /// `LogGroupWriter`, or a message of a class annotated with
  /// `@Log`, or `@LogMessages` up to fiber_log 1.
  static bool _isLog(Element? method) {
    final owner = method?.enclosingElement;
    if (owner is! ClassElement) return false;
    if (_fromLog(owner) && (owner.name == 'LogWriter' || owner.name == 'LogGroupWriter')) {
      return true;
    }
    return owner.metadata.annotations.any(_isLogGroup);
  }

  /// Whether [annotation] is the `@Log` of fiber_log, or its `@LogMessages`
  /// up to fiber_log 1, which `fiber_app` and `fiber_services` export.
  static bool _isLogGroup(ElementAnnotation annotation) {
    final constructor = annotation.element;
    if (constructor is! ConstructorElement) return false;
    final type = constructor.enclosingElement;
    return (type.name == 'Log' || type.name == 'LogMessages') && _fromLog(type);
  }

  static bool _fromLog(Element element) => element.library?.uri.toString().startsWith('package:fiber_log/') ?? false;
}
