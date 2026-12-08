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
import 'package:analyzer/dart/element/type.dart';

/// A value that `Format` writes for the user, found in an expression
/// written into a string: a `Money`, a `DateTime`, a `Duration`, one of
/// their fields such as `price.amount` or `date.day`, or a call to
/// `toStringAsFixed` or `toStringAsPrecision`.
final class FormattedValue {
  /// A price.
  static const FormattedValue money = FormattedValue._(
    kind: 'price',
    formatter: 'Format.currency.format(money: price)',
  );

  /// A date or a time.
  static const FormattedValue date = FormattedValue._(
    kind: 'date',
    formatter:
        'Format.date: short(date), medium, long, time, dateTime or dayMonth',
  );

  /// A duration.
  static const FormattedValue duration = FormattedValue._(
    kind: 'duration',
    formatter: 'Format.duration: short(duration: d), long or clock(d)',
  );

  /// A decimal number.
  static const FormattedValue decimal = FormattedValue._(
    kind: 'number',
    formatter: 'Format.number.decimal(value: n, digits: 2)',
  );

  /// The value, as the message names it.
  final String kind;

  /// The call of `Format` that writes it.
  final String formatter;

  const FormattedValue._({required this.kind, required this.formatter});

  /// The methods that write a number or a value as a string by hand.
  static const Set<String> writers = <String>{
    'toString',
    'toStringAsFixed',
    'toStringAsPrecision',
  };

  /// The value [expression] holds, or `null` when `Format` has nothing to
  /// write for it: `date`, `date.day` and `date.day.toString().padLeft(2)`
  /// all hold a date.
  static FormattedValue? of(Expression expression) {
    if (expression is MethodInvocation &&
        (expression.methodName.name == 'toStringAsFixed' ||
            expression.methodName.name == 'toStringAsPrecision')) {
      return decimal;
    }
    return _ofType(expression.staticType) ??
        switch (expression) {
          PropertyAccess(:final target?) => of(target),
          PrefixedIdentifier(:final prefix) => _ofType(prefix.staticType),
          MethodInvocation(:final target?) => of(target),
          ParenthesizedExpression(:final expression) => of(expression),
          _ => null,
        };
  }

  static FormattedValue? _ofType(DartType? type) {
    if (type is! InterfaceType) return null;
    final element = type.element;
    final library = element.library.uri.toString();
    if (library == 'dart:core') {
      return switch (element.name) {
        'DateTime' => date,
        'Duration' => duration,
        _ => null,
      };
    }
    return element.name == 'Money' &&
            library.startsWith('package:fiber_app/src/values/money/')
        ? money
        : null;
  }
}
