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

/// What `isEmpty` or `isNotEmpty` is read on, and whether after `trim()`.
///
/// ```dart
/// EmptyTest.of(expression); // text.trim().isEmpty: value text, trimmed
/// ```
final class EmptyTest {
  /// What the test is read on, before `trim()`.
  final Expression value;

  /// Whether it tests `isEmpty` rather than `isNotEmpty`.
  final bool isEmpty;

  /// Whether `trim()` comes before the test.
  final bool isTrimmed;

  /// The test of [value].
  const EmptyTest({required this.value, required this.isEmpty, required this.isTrimmed});

  /// The test [expression] makes, or null when it tests nothing empty.
  static EmptyTest? of(Expression expression) {
    if (expression is! PropertyAccess && expression is! PrefixedIdentifier) return null;
    final name = switch (expression) {
      PropertyAccess(:final propertyName) => propertyName.name,
      PrefixedIdentifier(:final identifier) => identifier.name,
      _ => '',
    };
    if (name != 'isEmpty' && name != 'isNotEmpty') return null;
    final target = switch (expression) {
      PropertyAccess(:final target) => target,
      PrefixedIdentifier(:final prefix) => prefix,
      _ => null,
    };
    if (target == null || (expression is PropertyAccess && expression.isNullAware)) return null;
    if (target is MethodInvocation && target.methodName.name == 'trim') {
      final trimmed = target.target;
      if (trimmed == null || target.isNullAware || target.argumentList.arguments.isNotEmpty) return null;
      return EmptyTest(value: trimmed, isEmpty: name == 'isEmpty', isTrimmed: true);
    }
    return EmptyTest(value: target, isEmpty: name == 'isEmpty', isTrimmed: false);
  }
}
