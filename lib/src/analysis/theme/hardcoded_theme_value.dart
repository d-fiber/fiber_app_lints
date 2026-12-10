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
import 'package:fiber_app_lints/src/analysis/code/generated_file.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_easings.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_insets.dart';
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

  /// A `Duration` given to a `duration` of a widget, such as the
  /// `duration:` of an `AnimatedOpacity`.
  duration,

  /// A `BorderRadius.circular`, a `BorderRadius.all(Radius.circular(...))`
  /// or a `Radius.circular` of a number.
  radius,

  /// A `SizedBox` with a number as its height or its width, and no child.
  gap,

  /// An `EdgeInsets` or an `EdgeInsetsDirectional` of numbers, such as
  /// `EdgeInsets.all(16)`: a padding of the layout when one gives the same
  /// sides, else its numbers read from the spaces.
  padding,

  /// A `ThemeChangeAnimation` of `fiber_app`, which belongs in the
  /// transitions of the theme.
  transition,

  /// A `BoxShadow`, which belongs in the shadows of the theme.
  shadow,

  /// A `Cubic` of numbers, or a curve of `Curves` given to a `curve:` of a
  /// widget, such as `curve: Curves.easeIn`, which belongs in the easings
  /// of the theme.
  easing,

  /// The `width:` of a `BorderSide` or of a `Border.all`, a number.
  border,

  /// An opacity between 0 and 1, both left out: the `opacity:` of an
  /// `Opacity`, the `alpha:` of `withValues` or the opacity of
  /// `withOpacity`.
  opacity,

  /// The `size:` of an icon, the generated `Icon` or a `FiberIcon`, a
  /// number.
  iconSize,
}

/// A value a screen writes by hand where the theme has one: a color, a
/// style of text, a duration, a radius, a space, a padding, a change of
/// mode, a shadow, an easing, a width of border, an opacity or the size of
/// an icon.
///
/// The rule `no_hardcoded_theme_value` and its quick fix share it, so the
/// fix replaces what the rule reports:
///
/// ```dart
/// final value = HardcodedThemeValue.of(node); // SizedBox(height: 16)
/// value?.suggestionIn(package: package, content: content); // Use Gap.medium()
/// ```
final class HardcodedThemeValue {
  /// What the value stands for.
  final HardcodedKind kind;

  /// The value written.
  final Expression node;

  /// The numbers written, which the quick fix replaces with values of the
  /// theme: the number of a radius, a padding, a width of border, an
  /// opacity or the size of an icon. None for a color, a style, a duration,
  /// an easing or a gap, which are replaced whole.
  final List<Expression> literals;

  /// The number written, in microseconds for a duration, or `null` when
  /// there is none or it is not a literal.
  final num? number;

  /// The `key:` of a gap, which the `Gap` keeps.
  final Expression? key;

  /// Whether a gap runs along a row, given as a width.
  final bool isHorizontal;

  const HardcodedThemeValue._({
    required this.kind,
    required this.node,
    this.literals = const <Expression>[],
    this.number,
    this.key,
    this.isHorizontal = false,
  });

  /// The value [node] writes by hand, or `null` when it writes none.
  static HardcodedThemeValue? of(Expression node) => switch (node) {
    InstanceCreationExpression() => _ofCreation(node),
    PrefixedIdentifier(:final prefix) when _isFlutterColors(prefix.element) && !_isInsideAStyle(node) =>
      HardcodedThemeValue._(kind: HardcodedKind.color, node: node),
    PrefixedIdentifier(:final prefix) when _isFlutterCurves(prefix.element) && _isGivenToACurve(node) =>
      HardcodedThemeValue._(kind: HardcodedKind.easing, node: node),
    PropertyAccess(:final realTarget)
        when realTarget is Identifier && _isFlutterColors(realTarget.element) && !_isInsideAStyle(node) =>
      HardcodedThemeValue._(kind: HardcodedKind.color, node: node),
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
    return HardcodedThemeValue._(kind: HardcodedKind.opacity, node: node, literals: <Expression>[opacity]);
  }

  static HardcodedThemeValue? _ofCreation(InstanceCreationExpression node) {
    final element = node.constructorName.type.element;
    final constructor = node.constructorName.name?.name;
    if (ThemeValues.isFlutterClass(element: element, name: 'Color')) {
      return _isInsideAStyle(node) ? null : HardcodedThemeValue._(kind: HardcodedKind.color, node: node);
    }
    if (ThemeValues.isFlutterClass(element: element, name: 'TextStyle') || _isThemeFont(element)) {
      return HardcodedThemeValue._(kind: HardcodedKind.textStyle, node: node);
    }
    if (_isFiberClass(element: element, name: 'ThemeChangeAnimation')) {
      return HardcodedThemeValue._(kind: HardcodedKind.transition, node: node);
    }
    if (ThemeValues.isFlutterClass(element: element, name: 'BoxShadow')) {
      return HardcodedThemeValue._(kind: HardcodedKind.shadow, node: node);
    }
    if (ThemeValues.isFlutterClass(element: element, name: 'Cubic')) {
      return ThemeCurve.keyOf(node) == null ? null : HardcodedThemeValue._(kind: HardcodedKind.easing, node: node);
    }
    final isBorderSide = constructor == null && ThemeValues.isFlutterClass(element: element, name: 'BorderSide');
    final isBorderAll = constructor == 'all' && ThemeValues.isFlutterClass(element: element, name: 'Border');
    if (isBorderSide || isBorderAll) {
      final width = namedArgumentValue(node: node, name: 'width');
      return width == null ? null : _withNumbers(kind: HardcodedKind.border, node: node, literals: <Expression>[width]);
    }
    if (constructor == null && ThemeValues.isFlutterClass(element: element, name: 'Opacity')) {
      final opacity = namedArgumentValue(node: node, name: 'opacity');
      return opacity == null ? null : _ofOpacity(node: node, opacity: opacity);
    }
    if (_isIcon(element: element, constructor: constructor)) {
      final size = namedArgumentValue(node: node, name: 'size');
      return size == null ? null : _withNumbers(kind: HardcodedKind.iconSize, node: node, literals: <Expression>[size]);
    }
    if (element is InterfaceElement && element.name == 'Duration' && element.library.uri.toString() == 'dart:core') {
      return _isGivenToADuration(node)
          ? HardcodedThemeValue._(kind: HardcodedKind.duration, node: node, number: ThemeValues.microsecondsOf(node))
          : null;
    }
    final arguments = node.argumentList.arguments;
    final isBorderRadius = ThemeValues.isFlutterClass(element: element, name: 'BorderRadius');
    final isRadius = ThemeValues.isFlutterClass(element: element, name: 'Radius');
    if (constructor == 'circular' && (isBorderRadius || isRadius) && arguments.length == 1) {
      if (isRadius && _isOfABorderRadius(node)) return null;
      return _withNumbers(
        kind: HardcodedKind.radius,
        node: node,
        literals: <Expression>[arguments.single.argumentExpression],
      );
    }
    if (constructor == 'all' && isBorderRadius && arguments.length == 1) {
      final radius = arguments.single.argumentExpression;
      if (radius is! InstanceCreationExpression || radius.constructorName.name?.name != 'circular') return null;
      final inner = radius.argumentList.arguments;
      return inner.length != 1
          ? null
          : _withNumbers(
              kind: HardcodedKind.radius,
              node: node,
              literals: <Expression>[inner.single.argumentExpression],
            );
    }
    if (ThemeValues.isFlutterClass(element: element, name: 'EdgeInsets') ||
        ThemeValues.isFlutterClass(element: element, name: 'EdgeInsetsDirectional')) {
      return _withNumbers(
        kind: HardcodedKind.padding,
        node: node,
        literals: <Expression>[for (final argument in arguments) argument.argumentExpression],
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
      return HardcodedThemeValue._(
        kind: HardcodedKind.gap,
        node: node,
        number: number,
        key: key?.argumentExpression,
        isHorizontal: height == null,
      );
    }
    return null;
  }

  /// The value of [kind] whose [literals] are all numbers, at least one of
  /// them not zero, or `null`.
  static HardcodedThemeValue? _withNumbers({
    required HardcodedKind kind,
    required Expression node,
    required List<Expression> literals,
  }) {
    var isZero = true;
    for (final literal in literals) {
      final number = ThemeValues.numberIn(literal);
      if (number == null) return null;
      if (number != 0) isZero = false;
    }
    return isZero ? null : HardcodedThemeValue._(kind: kind, node: node, literals: literals);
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

  /// Whether [node], a color, is written inside a `TextStyle`, a
  /// `ThemeFont` or a `BoxShadow`, which is reported whole.
  static bool _isInsideAStyle(Expression node) {
    for (AstNode? parent = node.parent; parent != null; parent = parent.parent) {
      if (parent is InstanceCreationExpression) {
        final element = parent.constructorName.type.element;
        if (ThemeValues.isFlutterClass(element: element, name: 'TextStyle') ||
            ThemeValues.isFlutterClass(element: element, name: 'BoxShadow') ||
            _isThemeFont(element)) {
          return true;
        }
      }
      if (parent is Statement || parent is ClassMember || parent is CompilationUnitMember) return false;
    }
    return false;
  }

  static bool _isThemeFont(Element? element) => _isFiberClass(element: element, name: 'ThemeFont');

  /// Whether [element], created with [constructor], is an icon: a
  /// `FiberIcon`, or a named constructor of the `Icon` the build generates
  /// in `lib/gen/`.
  static bool _isIcon({required Element? element, required String? constructor}) {
    if (_isFiberClass(element: element, name: 'FiberIcon')) return true;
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

  /// The part of the theme that holds the value.
  ThemePart get part => switch (kind) {
    HardcodedKind.color => ThemePart.colors,
    HardcodedKind.textStyle => ThemePart.fonts,
    HardcodedKind.duration => ThemePart.durations,
    HardcodedKind.radius => ThemePart.radii,
    HardcodedKind.gap || HardcodedKind.padding => ThemePart.spacing,
    HardcodedKind.transition => ThemePart.transitions,
    HardcodedKind.shadow => ThemePart.shadows,
    HardcodedKind.easing => ThemePart.easings,
    HardcodedKind.border => ThemePart.borders,
    HardcodedKind.opacity => ThemePart.opacities,
    HardcodedKind.iconSize => ThemePart.sizes,
  };

  /// The name of the easing of the theme of [package] that gives the same
  /// curve, or `null` when none does or the value is no easing.
  String? easingNameIn(Folder package) {
    final curve = kind == HardcodedKind.easing ? ThemeCurve.keyOf(node) : null;
    return curve == null ? null : ThemeEasings.of(package).nameOf(curve);
  }

  /// The numbers of the part of the theme of [package] the [literals] are
  /// read from: the group of icon sizes for the size of an icon.
  ThemeNumbers _numbersIn(Folder package) => kind == HardcodedKind.iconSize
      ? ThemeNumbers.ofIconSizes(package)
      : ThemeNumbers.of(package: package, part: part);

  /// The name of the padding of the layout of [package] that gives the
  /// same sides as a padding, or `null` when none does or the value is no
  /// padding.
  String? layoutNameIn(Folder package) {
    if (kind != HardcodedKind.padding) return null;
    final insets = ThemeInsets.of(node);
    return insets == null ? null : ThemeLayout.of(package).nameOf(insets);
  }

  /// The name of the value of the theme of [package] that gives [number],
  /// or `null` when none does or the value has no number.
  String? nameIn(Folder package) {
    final value = number;
    return value == null ? null : ThemeNumbers.of(package: package, part: part).nameOf(value);
  }

  /// The names of the values of the theme of [package] that give the
  /// [literals], in their order: `null` for a number no value gives, and
  /// for a zero, which stays.
  List<String?> namesIn(Folder package) {
    final numbers = _numbersIn(package);
    return <String?>[
      for (final literal in literals)
        switch (ThemeValues.numberIn(literal)) {
          null || 0 => null,
          final num value => numbers.nameOf(value),
        },
    ];
  }

  /// What the screen writes instead, read from [content], the code of the
  /// file: the values of the theme of [package] that give the same
  /// numbers, or the numbers no value gives.
  String suggestionIn({required Folder? package, required String content}) {
    final names = package == null ? <String?>[for (final _ in literals) null] : namesIn(package);
    final missing = <String>[
      for (var index = 0; index < literals.length; index++)
        if (names[index] == null && ThemeValues.numberIn(literals[index]) != 0) literals[index].toSource(),
    ];
    final name = package == null ? null : nameIn(package);
    final layout = package == null ? null : layoutNameIn(package);
    final easing = package == null ? null : easingNameIn(package);
    return switch (kind) {
      HardcodedKind.padding when layout != null => 'Use Theme.layout.$layout',
      HardcodedKind.shadow => 'Use Theme.shadows.<shadow>, or a shadow added to Shadows',
      HardcodedKind.easing when easing != null => 'Use Theme.easings.$easing',
      HardcodedKind.easing => _noValue(),
      HardcodedKind.transition => 'Use Theme.transitions.themeChange, or a transition added to Transitions',
      HardcodedKind.color => 'Use Theme.colors.<group>.<color>',
      HardcodedKind.textStyle => 'Use Text.<style>(...) or Theme.fonts.<style>',
      HardcodedKind.duration || HardcodedKind.gap when name == null => _noValue(),
      HardcodedKind.duration => 'Use Theme.durations.$name',
      HardcodedKind.gap => 'Use ${gapOf(name: name ?? '', content: content)}',
      HardcodedKind.radius ||
      HardcodedKind.padding ||
      HardcodedKind.border ||
      HardcodedKind.opacity ||
      HardcodedKind.iconSize when missing.isNotEmpty => _noValue(missing.join(', ')),
      HardcodedKind.radius ||
      HardcodedKind.padding ||
      HardcodedKind.border ||
      HardcodedKind.opacity ||
      HardcodedKind.iconSize => 'Use ${writtenWith(names: names, prefix: '', content: content)}',
    };
  }

  String _noValue([String? numbers]) {
    final value = number;
    final shown =
        numbers ??
        switch (kind) {
          HardcodedKind.duration when value != null => '${value / 1000} ms',
          _ => '${value ?? node.toSource()}',
        };
    final read = kind == HardcodedKind.iconSize ? 'Theme.sizes.<icon sizes>' : 'Theme.${part.name}';
    return 'No value of $read gives $shown: add one to the theme, or use the nearest';
  }

  /// The `Gap` named [name] that replaces a gap, read with [prefix], with
  /// its key, read from [content], and its axis.
  String gapOf({required String name, required String content, String prefix = ''}) {
    final written = key;
    final arguments = <String>[
      if (written != null) 'key: ${content.substring(written.offset, written.end)}',
      if (isHorizontal) 'axis: Axis.horizontal',
    ];
    return '${prefix}Gap.$name(${arguments.join(', ')})';
  }

  /// The code of [node] in [content], without its `const`, with each of
  /// the [literals] replaced by the value of `Theme` named in [names], read
  /// with [prefix].
  String writtenWith({required List<String?> names, required String prefix, required String content}) {
    final buffer = StringBuffer();
    final value = node;
    var at = value is InstanceCreationExpression && value.keyword != null ? value.constructorName.offset : value.offset;
    for (var index = 0; index < literals.length; index++) {
      final literal = literals[index];
      final name = names[index];
      if (name == null) continue;
      buffer
        ..write(content.substring(at, literal.offset))
        ..write('${prefix}Theme.${part.name}.$name');
      at = literal.end;
    }
    buffer.write(content.substring(at, value.end));
    return buffer.toString();
  }
}
