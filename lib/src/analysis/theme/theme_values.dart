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

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';

/// The values of a class of the theme: its getters, those Fiber reads,
/// which override a getter of Fiber, and those the app adds, and the
/// number a value of a scale is written with.
///
/// ```dart
/// ThemeValues.gettersOf(spacing); // none, tiny, small, ...
/// ThemeValues.numberOf(getter); // 16 for `double get medium => 16;`
/// ```
final class ThemeValues {
  const ThemeValues._();

  /// The instance getters of [declaration], in the order they are written.
  static List<MethodDeclaration> gettersOf(ClassDeclaration declaration) => <MethodDeclaration>[
    for (final member in declaration.body.members)
      if (member is MethodDeclaration && member.isGetter && !member.isStatic) member,
  ];

  /// Whether [node] is a value Fiber reads: a getter that overrides one of
  /// a class it extends, one Fiber requires, written with `@override`, or
  /// one Fiber gives a default for, written without. Once the file is
  /// resolved, the classes above it tell, so an `@override` on a getter
  /// Fiber does not declare does not count; a file only parsed is read from
  /// its `@override`.
  static bool isOverride(AnnotatedNode node) {
    final element = node is MethodDeclaration ? node.declaredFragment?.element : null;
    final owner = element?.enclosingElement;
    final name = element?.name;
    if (element == null || owner is! InterfaceElement || name == null) {
      return node.metadata.any((annotation) => annotation.name.name == 'override');
    }
    return owner.allSupertypes.any(
      (type) => type.element.getGetter(name) != null || type.element.getField(name) != null,
    );
  }

  /// The getters of [declaration] the app adds, those Fiber asks for left
  /// out.
  static List<MethodDeclaration> addedOf(ClassDeclaration declaration) => <MethodDeclaration>[
    for (final getter in gettersOf(declaration))
      if (!isOverride(getter)) getter,
  ];

  /// The expression [getter] gives, or `null` when its body is not
  /// `=> value`.
  static Expression? valueOf(MethodDeclaration getter) => switch (getter.body) {
    ExpressionFunctionBody(:final expression) => expression,
    _ => null,
  };

  /// The number [getter] is written with, in microseconds for a
  /// `Duration`, or `null` when it is not a literal: `16` for `=> 16`,
  /// `300000` for `=> const Duration(milliseconds: 300)`.
  static num? numberOf(MethodDeclaration getter) {
    final value = valueOf(getter);
    return value == null ? null : numberIn(value);
  }

  /// The number [expression] is written with, as [numberOf] reads it: a
  /// literal, a sum, a difference or a product of literals, `double.infinity`,
  /// or a `Duration` of literals, `Duration.zero` and `.zero` included.
  static num? numberIn(Expression expression) => switch (expression) {
    IntegerLiteral(:final value) => value,
    DoubleLiteral(:final value) => value,
    PrefixExpression(:final operator, :final operand) when operator.lexeme == '-' => switch (numberIn(operand)) {
      final num number => -number,
      null => null,
    },
    ParenthesizedExpression(:final expression) => numberIn(expression),
    BinaryExpression(:final leftOperand, :final operator, :final rightOperand) => _fold(
      left: numberIn(leftOperand),
      operator: operator.lexeme,
      right: numberIn(rightOperand),
    ),
    PrefixedIdentifier(:final prefix, :final identifier) => _constantOf(type: prefix.name, name: identifier.name),
    DotShorthandPropertyAccess(:final propertyName) when propertyName.name == 'zero' => 0,
    InstanceCreationExpression() ||
    DotShorthandConstructorInvocation() ||
    DotShorthandInvocation() => microsecondsOf(expression),
    _ => null,
  };

  /// The microseconds of a `Duration` written with numbers only, such as
  /// `Duration(milliseconds: 300)` or `.new(milliseconds: 300)`, or `null`
  /// for any other expression.
  static int? microsecondsOf(Expression creation) {
    final arguments = switch (creation) {
      InstanceCreationExpression(:final constructorName, :final argumentList)
          when constructorName.type.name.lexeme == 'Duration' && constructorName.name == null =>
        argumentList,
      DotShorthandConstructorInvocation(:final constructorName, :final argumentList)
          when constructorName.name == 'new' && _isDurationOrUnknown(creation.staticType) =>
        argumentList,
      DotShorthandInvocation(:final memberName, :final argumentList)
          when memberName.name == 'new' && _isDurationOrUnknown(creation.staticType) =>
        argumentList,
      _ => null,
    };
    if (arguments == null) return null;
    var total = 0;
    for (final argument in arguments.arguments) {
      if (argument is! NamedArgument) return null;
      final unit = _microsecondsPer[argument.name.lexeme];
      final value = numberIn(argument.argumentExpression);
      if (unit == null || value is! int) return null;
      total += value * unit;
    }
    return total;
  }

  static bool _isDurationOrUnknown(DartType? type) => type == null || isCoreType(type: type, name: 'Duration');

  static num? _fold({required num? left, required String operator, required num? right}) {
    if (left == null || right == null) return null;
    return switch (operator) {
      '+' => left + right,
      '-' => left - right,
      '*' => left * right,
      _ => null,
    };
  }

  static num? _constantOf({required String type, required String name}) => switch ('$type.$name') {
    'Duration.zero' => 0,
    'double.infinity' => double.infinity,
    _ => null,
  };

  /// The microseconds in one of each unit of a `Duration`.
  static const Map<String, int> _microsecondsPer = <String, int>{
    'days': Duration.microsecondsPerDay,
    'hours': Duration.microsecondsPerHour,
    'minutes': Duration.microsecondsPerMinute,
    'seconds': Duration.microsecondsPerSecond,
    'milliseconds': Duration.microsecondsPerMillisecond,
    'microseconds': 1,
  };

  /// Whether [type] is the class [name] of Flutter or of `dart:ui`, such as
  /// `Color` or `TextStyle`.
  static bool isFlutterType({required DartType? type, required String name}) =>
      type is InterfaceType && isFlutterClass(element: type.element, name: name);

  /// Whether [element] is the class [name] of Flutter or of `dart:ui`.
  static bool isFlutterClass({required Element? element, required String name}) =>
      element is InterfaceElement &&
      element.name == name &&
      (FlutterElement.isFlutter(element) || element.library.uri.toString() == 'dart:ui');

  /// Whether [type] is the class [name] of `fiber_app`, such as
  /// `ThemeChangeAnimation`.
  static bool isFiberType({required DartType? type, required String name}) =>
      type is InterfaceType &&
      type.element.name == name &&
      type.element.library.uri.toString().startsWith('package:fiber_app/');

  /// Whether [type] is the class [name] of `dart:core`, such as `Duration`.
  static bool isCoreType({required DartType? type, required String name}) =>
      type is InterfaceType && type.element.name == name && type.element.library.uri.toString() == 'dart:core';
}
