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
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/ast/named_arguments.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_numbers.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_values.dart';

/// What a value written in a screen stands for in the theme.
enum HardcodedKind {
  /// A `Color`, or a color of Flutter such as `Colors.red`.
  color,

  /// A `TextStyle`, or a `ThemeFont` of `fiber_app`, which belongs in the
  /// fonts of the theme.
  textStyle,

  /// A `Duration`.
  duration,

  /// A `BorderRadius.circular` or a `Radius.circular` of a number.
  radius,

  /// A `SizedBox` with a number as its height or its width, and no child.
  gap,
}

/// A value a screen writes by hand where the theme has one: a color, a
/// style of text, a duration, a radius or a space.
///
/// The rule `no_hardcoded_theme_value` and its quick fix share it, so the
/// fix replaces what the rule reports:
///
/// ```dart
/// final value = HardcodedThemeValue.of(node); // SizedBox(height: 16)
/// value?.suggestionIn(package); // Gap.medium()
/// ```
final class HardcodedThemeValue {
  /// What the value stands for.
  final HardcodedKind kind;

  /// The number written, in microseconds for a duration, or `null` when
  /// there is none or it is not a literal.
  final num? number;

  /// The literal of a radius, which the quick fix replaces.
  final Expression? literal;

  /// Whether a gap runs along a row, given as a width.
  final bool isHorizontal;

  const HardcodedThemeValue._({required this.kind, this.number, this.literal, this.isHorizontal = false});

  /// The value [node] writes by hand, or `null` when it writes none.
  static HardcodedThemeValue? of(Expression node) => switch (node) {
    InstanceCreationExpression() => _ofCreation(node),
    PrefixedIdentifier(:final prefix) when _isFlutterColors(prefix.element) => const HardcodedThemeValue._(
      kind: HardcodedKind.color,
    ),
    PropertyAccess(:final realTarget) when realTarget is Identifier && _isFlutterColors(realTarget.element) =>
      const HardcodedThemeValue._(kind: HardcodedKind.color),
    _ => null,
  };

  static HardcodedThemeValue? _ofCreation(InstanceCreationExpression node) {
    final element = node.constructorName.type.element;
    final constructor = node.constructorName.name?.name;
    if (ThemeValues.isFlutterClass(element: element, name: 'Color')) {
      return const HardcodedThemeValue._(kind: HardcodedKind.color);
    }
    if (ThemeValues.isFlutterClass(element: element, name: 'TextStyle') || _isThemeFont(element)) {
      return const HardcodedThemeValue._(kind: HardcodedKind.textStyle);
    }
    if (element is InterfaceElement && element.name == 'Duration' && element.library.uri.toString() == 'dart:core') {
      return HardcodedThemeValue._(kind: HardcodedKind.duration, number: ThemeValues.microsecondsOf(node));
    }
    final arguments = node.argumentList.arguments;
    final isCircular =
        constructor == 'circular' &&
        (ThemeValues.isFlutterClass(element: element, name: 'BorderRadius') ||
            ThemeValues.isFlutterClass(element: element, name: 'Radius'));
    if (isCircular && arguments.length == 1) {
      final literal = arguments.single.argumentExpression;
      final number = ThemeValues.numberIn(literal);
      return number == null
          ? null
          : HardcodedThemeValue._(kind: HardcodedKind.radius, number: number, literal: literal);
    }
    if (constructor == null &&
        ThemeValues.isFlutterClass(element: element, name: 'SizedBox') &&
        namedArgument(node: node, name: 'child') == null) {
      final height = namedArgumentValue(node: node, name: 'height');
      final width = namedArgumentValue(node: node, name: 'width');
      final size = height ?? width;
      final number = size == null || (height != null && width != null) ? null : ThemeValues.numberIn(size);
      if (number == null || arguments.length != 1) return null;
      return HardcodedThemeValue._(kind: HardcodedKind.gap, number: number, isHorizontal: height == null);
    }
    return null;
  }

  static bool _isThemeFont(Element? element) =>
      element is InterfaceElement &&
      element.name == 'ThemeFont' &&
      element.library.uri.toString().startsWith('package:fiber_app/');

  static bool _isFlutterColors(Element? element) =>
      element is InterfaceElement &&
      (element.name == 'Colors' || element.name == 'CupertinoColors') &&
      FlutterElement.isFlutter(element);

  /// The part of the theme that holds the value.
  ThemePart get part => switch (kind) {
    HardcodedKind.color => ThemePart.colors,
    HardcodedKind.textStyle => ThemePart.fonts,
    HardcodedKind.duration => ThemePart.durations,
    HardcodedKind.radius => ThemePart.radii,
    HardcodedKind.gap => ThemePart.spacing,
  };

  /// The name of the value of the theme of [package] that gives [number],
  /// or `null` when none does or the value has no number.
  String? nameIn(Folder package) {
    final value = number;
    return value == null ? null : ThemeNumbers.of(package: package, part: part).nameOf(value);
  }

  /// What the screen writes instead, with the name of the value of the
  /// theme of [package] that gives the same number when there is one.
  String suggestionIn(Folder? package) {
    final name = package == null ? null : nameIn(package);
    return switch (kind) {
      HardcodedKind.color => 'Theme.colors.<group>.<color>',
      HardcodedKind.textStyle => 'Text.<style>(...) or Theme.fonts.<style>',
      HardcodedKind.duration || HardcodedKind.radius => 'Theme.${part.name}.${name ?? '<name>'}',
      HardcodedKind.gap =>
        isHorizontal ? 'Gap.${name ?? '<space>'}(axis: Axis.horizontal)' : 'Gap.${name ?? '<space>'}()',
    };
  }
}
