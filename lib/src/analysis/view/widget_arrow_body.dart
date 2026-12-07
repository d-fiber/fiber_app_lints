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
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';

/// A `=>` body that returns a Flutter widget, and the block that replaces
/// it.
///
/// ```dart
/// Widget build(BuildContext context) => const Text('Tasks');
/// ```
///
/// becomes
///
/// ```dart
/// Widget build(BuildContext context) {
///   return const Text('Tasks');
/// }
/// ```
final class WidgetArrowBody {
  /// The `=>` body to replace.
  final ExpressionFunctionBody body;

  /// The [body] that returns a widget.
  const WidgetArrowBody._(this.body);

  /// The body of [body] to write as a block, or `null` when [body] is a
  /// block already or does not return a widget.
  static WidgetArrowBody? of(FunctionBody body) {
    if (body is! ExpressionFunctionBody ||
        body.isGenerator ||
        !_isWidget(body.expression.staticType)) {
      return null;
    }
    return WidgetArrowBody._(body);
  }

  static bool _isWidget(DartType? type) => switch (type) {
    TypeParameterType(:final bound) => _isWidget(bound),
    _ => _isInterfaceWidget(type),
  };

  static bool _isInterfaceWidget(DartType? type) =>
      type is InterfaceType &&
      <InterfaceType>[type, ...type.element.allSupertypes].any(
        (candidate) => FlutterElement.isFlutterClass(
          element: candidate.element,
          name: 'Widget',
        ),
      );

  /// Where the replaced text starts: at `=>`.
  int get offset => body.functionDefinition.offset;

  /// Where the replaced text ends, after the `;` of a declaration.
  int get end => body.end;

  /// The new body, read from [content], the text of the file. A comment
  /// between `=>` and the widget goes above `return`, and one after the
  /// widget stays after it.
  String replacement(String content) {
    final expression = body.expression;
    final before = content
        .substring(body.functionDefinition.end, expression.offset)
        .trim();
    final source = content.substring(expression.offset, expression.end);
    final after = content
        .substring(expression.end, body.semicolon?.offset ?? expression.end)
        .trim();
    final lead = before.isEmpty ? '' : '$before\n';
    final tail = after.isEmpty
        ? ''
        : after.contains('//')
        ? ' $after\n'
        : ' $after';
    return '{\n${lead}return $source$tail;\n}';
  }
}
