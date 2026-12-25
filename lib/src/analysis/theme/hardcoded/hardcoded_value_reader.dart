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
import 'package:fiber_app_lints/src/analysis/ast/named_arguments.dart';
import 'package:fiber_app_lints/src/analysis/code/generated_file.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/theme/hardcoded/hardcoded_theme_value.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_easings.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_values.dart';

/// Reads the values a screen writes by hand where the theme has one, by
/// what is written: a creation such as `EdgeInsets.all(16)`, a color of
/// `Colors`, a curve of `Curves`, or an opacity given to a color.
///
/// ```dart
/// HardcodedValueReader.read(node); // HardcodedGap for SizedBox(height: 16)
/// ```
abstract final class HardcodedValueReader {
  /// The value [node] writes by hand, or `null` when it writes none.
  static HardcodedThemeValue? read(Expression node) => switch (node) {
    InstanceCreationExpression() => _ofCreation(node),
    PrefixedIdentifier(:final prefix) when _isFlutterColors(prefix.element) && !_isInsideAStyle(node) => HardcodedColor(
      node,
    ),
    PrefixedIdentifier(:final prefix) when _isFlutterCurves(prefix.element) && _isGivenToACurve(node) =>
      HardcodedEasing(node),
    PropertyAccess(:final realTarget)
        when realTarget is Identifier && _isFlutterColors(realTarget.element) && !_isInsideAStyle(node) =>
      HardcodedColor(node),
    MethodInvocation() => _ofInvocation(node),
    _ => null,
  };

  /// The opacity [node] gives a color by hand: `withValues(alpha: 0.5)` or
  /// `withOpacity(0.5)` on a `Color`.
  static HardcodedThemeValue? _ofInvocation(MethodInvocation node) {
    final target = node.realTarget;
    if (target == null || !ThemeValues.isFlutterType(type: target.staticType, name: 'Color')) return null;
    final opacity = switch (node.methodName.name) {
      'withValues' => <Expression>[
        for (final argument in node.argumentList.arguments)
          if (argument is NamedArgument && argument.name.lexeme == 'alpha') argument.argumentExpression,
      ].firstOrNull,
      'withOpacity' when node.argumentList.arguments.length == 1 =>
        node.argumentList.arguments.single.argumentExpression,
      _ => null,
    };
    return opacity == null ? null : _ofOpacity(node: node, opacity: opacity);
  }

  /// The opacity [opacity] written in [node], when it is a number between
  /// 0 and 1: 0 hides and 1 shows, which no theme value stands for.
  static HardcodedThemeValue? _ofOpacity({required Expression node, required Expression opacity}) {
    final number = ThemeValues.numberIn(opacity);
    if (number == null || number <= 0 || number >= 1) return null;
    return HardcodedOpacity(node, literals: <Expression>[opacity]);
  }

  static HardcodedThemeValue? _ofCreation(InstanceCreationExpression node) {
    final element = node.constructorName.type.element;
    final constructor = node.constructorName.name?.name;
    if (ThemeValues.isFlutterClass(element: element, name: 'Color')) {
      return _isInsideAStyle(node) ? null : HardcodedColor(node);
    }
    if (ThemeValues.isFlutterClass(element: element, name: 'TextStyle') || _isFont(element)) {
      return HardcodedTextStyle(node);
    }
    if (_isFiberClass(element: element, name: 'ThemeChangeAnimation')) {
      return HardcodedTransition(node);
    }
    if (ThemeValues.isFlutterClass(element: element, name: 'BoxShadow')) {
      return HardcodedShadow(node);
    }
    if (ThemeValues.isFlutterClass(element: element, name: 'Cubic')) {
      return ThemeCurve.keyOf(node) == null ? null : HardcodedEasing(node);
    }
    final isBorderSide = constructor == null && ThemeValues.isFlutterClass(element: element, name: 'BorderSide');
    final isBorderAll = constructor == 'all' && ThemeValues.isFlutterClass(element: element, name: 'Border');
    if (isBorderSide || isBorderAll) {
      final width = namedArgumentValue(node: node, name: 'width');
      return width == null ? null : _withNumbers(HardcodedBorder(node, literals: <Expression>[width]));
    }
    if (constructor == null && ThemeValues.isFlutterClass(element: element, name: 'Opacity')) {
      final opacity = namedArgumentValue(node: node, name: 'opacity');
      return opacity == null ? null : _ofOpacity(node: node, opacity: opacity);
    }
    if (_isIcon(element: element, constructor: constructor)) {
      final size = namedArgumentValue(node: node, name: 'size');
      return size == null ? null : _withNumbers(HardcodedIconSize(node, literals: <Expression>[size]));
    }
    if (element is InterfaceElement && element.name == 'Duration' && element.library.uri.toString() == 'dart:core') {
      return _isGivenToADuration(node) ? HardcodedDuration(node, number: ThemeValues.microsecondsOf(node)) : null;
    }
    final arguments = node.argumentList.arguments;
    final isBorderRadius = ThemeValues.isFlutterClass(element: element, name: 'BorderRadius');
    final isRadius = ThemeValues.isFlutterClass(element: element, name: 'Radius');
    if (constructor == 'circular' && (isBorderRadius || isRadius) && arguments.length == 1) {
      if (isRadius && _isOfABorderRadius(node)) return null;
      return _withNumbers(HardcodedRadius(node, literals: <Expression>[arguments.single.argumentExpression]));
    }
    if (constructor == 'all' && isBorderRadius && arguments.length == 1) {
      final radius = arguments.single.argumentExpression;
      if (radius is! InstanceCreationExpression || radius.constructorName.name?.name != 'circular') return null;
      final inner = radius.argumentList.arguments;
      return inner.length != 1
          ? null
          : _withNumbers(HardcodedRadius(node, literals: <Expression>[inner.single.argumentExpression]));
    }
    if (ThemeValues.isFlutterClass(element: element, name: 'EdgeInsets') ||
        ThemeValues.isFlutterClass(element: element, name: 'EdgeInsetsDirectional')) {
      return _withNumbers(
        HardcodedPadding(node, literals: <Expression>[for (final argument in arguments) argument.argumentExpression]),
      );
    }
    if (constructor == null &&
        ThemeValues.isFlutterClass(element: element, name: 'SizedBox') &&
        namedArgument(node: node, name: 'child') == null) {
      final height = namedArgumentValue(node: node, name: 'height');
      final width = namedArgumentValue(node: node, name: 'width');
      final key = namedArgument(node: node, name: 'key');
      final size = height ?? width;
      final number = size == null || (height != null && width != null) ? null : ThemeValues.numberIn(size);
      if (number == null || arguments.length != (key == null ? 1 : 2)) return null;
      return HardcodedGap(node, number: number, key: key?.argumentExpression, isHorizontal: height == null);
    }
    return null;
  }

  /// [value] when its literals are all numbers, at least one of them not
  /// zero, or `null`.
  static HardcodedNumbers? _withNumbers(HardcodedNumbers value) {
    var isZero = true;
    for (final literal in value.literals) {
      final number = ThemeValues.numberIn(literal);
      if (number == null) return null;
      if (number != 0) isZero = false;
    }
    return isZero ? null : value;
  }

  /// Whether [node] is given to a parameter named after a duration, such as
  /// `duration:` or `reverseDuration:`, rather than to a `Timer` or a
  /// `Future.delayed`, which wait and do not animate.
  static bool _isGivenToADuration(Expression node) {
    var parent = node.parent;
    while (parent is ParenthesizedExpression) {
      parent = parent.parent;
    }
    if (parent is! NamedArgument) return false;
    final name = parent.name.lexeme;
    final call = parent.parent?.parent;
    if (call is InstanceCreationExpression &&
        _isFiberClass(element: call.constructorName.type.element, name: 'ThemeChangeAnimation')) {
      return false;
    }
    return name == 'duration' || name.endsWith('Duration');
  }

  /// Whether [node], a `Radius.circular`, is the radius of a
  /// `BorderRadius.all`, reported whole.
  static bool _isOfABorderRadius(InstanceCreationExpression node) {
    final creation = node.parent?.parent;
    return creation is InstanceCreationExpression &&
        creation.constructorName.name?.name == 'all' &&
        ThemeValues.isFlutterClass(element: creation.constructorName.type.element, name: 'BorderRadius');
  }

  /// Whether [node], a color, is written inside a `TextStyle` or a
  /// `BoxShadow`, which is reported whole.
  static bool _isInsideAStyle(Expression node) {
    for (AstNode? parent = node.parent; parent != null; parent = parent.parent) {
      if (parent is InstanceCreationExpression) {
        final element = parent.constructorName.type.element;
        if (ThemeValues.isFlutterClass(element: element, name: 'TextStyle') ||
            ThemeValues.isFlutterClass(element: element, name: 'BoxShadow')) {
          return true;
        }
      }
      if (parent is Statement || parent is ClassMember || parent is CompilationUnitMember) return false;
    }
    return false;
  }

  static bool _isFont(Element? element) => _isFiberClass(element: element, name: 'Font');

  /// Whether [element], created with [constructor], is an icon: a
  /// `RawIcon`, or a named constructor of the `Icon` the build generates
  /// in `lib/gen/`.
  static bool _isIcon({required Element? element, required String? constructor}) {
    if (_isFiberClass(element: element, name: 'RawIcon')) return true;
    if (element is! InterfaceElement || element.name != 'Icon' || constructor == null) return false;
    final uri = element.library.uri;
    return uri.isScheme('package') && isGeneratedPath('lib/${uri.pathSegments.skip(1).join('/')}');
  }

  /// Whether [node], a curve of `Curves`, is given to a parameter named
  /// after a curve, such as `curve:` or `reverseCurve:`.
  static bool _isGivenToACurve(Expression node) {
    var parent = node.parent;
    while (parent is ParenthesizedExpression) {
      parent = parent.parent;
    }
    if (parent is! NamedArgument) return false;
    final name = parent.name.lexeme;
    return name == 'curve' || name.endsWith('Curve');
  }

  static bool _isFlutterCurves(Element? element) =>
      element is InterfaceElement && element.name == 'Curves' && FlutterElement.isFlutter(element);

  static bool _isFiberClass({required Element? element, required String name}) =>
      element is InterfaceElement &&
      element.name == name &&
      element.library.uri.toString().startsWith('package:fiber_app/');

  static bool _isFlutterColors(Element? element) =>
      element is InterfaceElement &&
      (element.name == 'Colors' || element.name == 'CupertinoColors') &&
      FlutterElement.isFlutter(element);
}
