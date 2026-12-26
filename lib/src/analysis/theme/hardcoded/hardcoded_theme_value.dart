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
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/theme/hardcoded/hardcoded_value_reader.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_easings.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_insets.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_numbers.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_values.dart';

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
sealed class HardcodedThemeValue {
  /// The value written.
  final Expression node;

  /// The value written as [node].
  const HardcodedThemeValue(this.node);

  /// The value [node] writes by hand, or `null` when it writes none.
  static HardcodedThemeValue? of(Expression node) => HardcodedValueReader.read(node);

  /// The part of the theme that holds the value.
  ThemePart get part;

  /// What the screen writes instead, read from [content], the code of the
  /// file: the values of the theme of [package] that give the same
  /// numbers, or the numbers no value gives.
  String suggestionIn({required Folder? package, required String content});

  /// How the part of the theme is read, in the suggestion when it has no
  /// value to give.
  String get themeRead => 'Theme.${part.name}';

  /// The value as the suggestion shows it when the theme has none.
  String get shown => node.toSource();

  /// The suggestion when no value of the theme gives [numbers], or the
  /// value [shown] when there are none.
  String noValue([String? numbers]) =>
      'No value of $themeRead gives ${numbers ?? shown}: add one to the theme, or use the nearest';
}

/// A `Color`, or a color of Flutter such as `Colors.red`.
final class HardcodedColor extends HardcodedThemeValue {
  /// The color written as [node].
  const HardcodedColor(super.node);

  @override
  ThemePart get part => ThemePart.colors;

  @override
  String suggestionIn({required Folder? package, required String content}) => 'Use Theme.colors.<group>.<color>';
}

/// A `TextStyle`, or a `Font` of `fiber_app`, which belongs in the fonts of
/// the theme.
final class HardcodedTextStyle extends HardcodedThemeValue {
  /// The style written as [node].
  const HardcodedTextStyle(super.node);

  @override
  ThemePart get part => ThemePart.fonts;

  @override
  String suggestionIn({required Folder? package, required String content}) =>
      'Use Text.<style>(...) or Theme.fonts.<style>';
}

/// A `ThemeChangeAnimation` of `fiber_app`, which belongs in the
/// transitions of the theme.
final class HardcodedTransition extends HardcodedThemeValue {
  /// The transition written as [node].
  const HardcodedTransition(super.node);

  @override
  ThemePart get part => ThemePart.transitions;

  @override
  String suggestionIn({required Folder? package, required String content}) =>
      'Use Theme.transitions.themeChange, or a transition added to Transitions';
}

/// A `BoxShadow`, which belongs in the shadows of the theme.
final class HardcodedShadow extends HardcodedThemeValue {
  /// The shadow written as [node].
  const HardcodedShadow(super.node);

  @override
  ThemePart get part => ThemePart.shadows;

  @override
  String suggestionIn({required Folder? package, required String content}) =>
      'Use Theme.shadows.<shadow>, or a shadow added to Shadows';
}

/// A `Cubic` of numbers, or a curve of `Curves` given to a `curve:` of a
/// widget, such as `curve: Curves.easeIn`, which belongs in the easings of
/// the theme.
final class HardcodedEasing extends HardcodedThemeValue {
  /// The easing written as [node].
  const HardcodedEasing(super.node);

  @override
  ThemePart get part => ThemePart.easings;

  /// The name of the easing of the theme of [package] that gives the same
  /// curve, or `null` when none does.
  String? easingNameIn(Folder package) {
    final curve = ThemeCurve.keyOf(node);
    return curve == null ? null : ThemeEasings.of(package).nameOf(curve);
  }

  @override
  String suggestionIn({required Folder? package, required String content}) {
    final easing = package == null ? null : easingNameIn(package);
    return easing != null ? 'Use Theme.easings.$easing' : noValue();
  }
}

/// A value the theme gives by one number: a duration or a gap.
sealed class HardcodedAmount extends HardcodedThemeValue {
  /// The number written, in microseconds for a duration, or `null` when
  /// it is not a literal.
  final num? number;

  /// The value written as [node], of [number].
  const HardcodedAmount(super.node, {required this.number});

  /// The name of the value of the theme of [package] that gives [number],
  /// or `null` when none does.
  String? nameIn(Folder package) {
    final value = number;
    return value == null ? null : ThemeNumbers.of(package: package, part: part).nameOf(value);
  }
}

/// A `Duration` given to a `duration` of a widget, such as the `duration:`
/// of an `AnimatedOpacity`.
final class HardcodedDuration extends HardcodedAmount {
  /// The duration written as [node], of [number] microseconds.
  const HardcodedDuration(super.node, {required super.number});

  @override
  ThemePart get part => ThemePart.durations;

  @override
  String get shown {
    final value = number;
    return value != null ? '${value / 1000} ms' : node.toSource();
  }

  @override
  String suggestionIn({required Folder? package, required String content}) {
    final name = package == null ? null : nameIn(package);
    return name == null ? noValue() : 'Use Theme.durations.$name';
  }
}

/// A `SizedBox` with a number as its height or its width, and no child.
final class HardcodedGap extends HardcodedAmount {
  /// The `key:` of the gap, which the `Gap` keeps.
  final Expression? key;

  /// Whether the gap runs along a row, given as a width.
  final bool isHorizontal;

  /// The gap written as [node], of [number].
  const HardcodedGap(super.node, {required num super.number, required this.key, required this.isHorizontal});

  @override
  ThemePart get part => ThemePart.spacing;

  @override
  String get shown => '$number';

  @override
  String suggestionIn({required Folder? package, required String content}) {
    final name = package == null ? null : nameIn(package);
    return name == null ? noValue() : 'Use ${gapOf(name: name, content: content)}';
  }

  /// The `Gap` named [name] that replaces the gap, read with [prefix], with
  /// its key, read from [content], and its axis.
  String gapOf({required String name, required String content, String prefix = ''}) {
    final written = key;
    final arguments = <String>[
      if (written != null) 'key: ${content.substring(written.offset, written.end)}',
      if (isHorizontal) 'axis: Axis.horizontal',
    ];
    return '${prefix}Gap.$name(${arguments.join(', ')})';
  }
}

/// A value whose numbers the quick fix replaces one by one with values of
/// the theme: a radius, a padding, a width of border, an opacity or the
/// size of an icon.
sealed class HardcodedNumbers extends HardcodedThemeValue {
  /// The numbers written, at least one of them not zero.
  final List<Expression> literals;

  /// The value written as [node], with [literals].
  const HardcodedNumbers(super.node, {required this.literals});

  /// The numbers of the part of the theme of [package] the [literals] are
  /// read from.
  ThemeNumbers numbersIn(Folder package) => ThemeNumbers.of(package: package, part: part);

  /// The names of the values of the theme of [package] that give the
  /// [literals], in their order: `null` for a number no value gives, and
  /// for a zero, which stays.
  List<String?> namesIn(Folder package) {
    final numbers = numbersIn(package);
    return literals
        .map(
          (literal) => switch (ThemeValues.numberIn(literal)) {
            null || 0 => null,
            final num value => numbers.nameOf(value),
          },
        )
        .toList();
  }

  @override
  String suggestionIn({required Folder? package, required String content}) {
    final names = package == null ? literals.map<String?>((_) => null).toList() : namesIn(package);
    final missing = <String>[
      for (var index = 0; index < literals.length; index++)
        if (names[index] == null && ThemeValues.numberIn(literals[index]) != 0) literals[index].toSource(),
    ];
    return missing.isNotEmpty
        ? noValue(missing.join(', '))
        : 'Use ${writtenWith(names: names, prefix: '', content: content)}';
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

/// A `BorderRadius.circular`, a `BorderRadius.all(Radius.circular(...))` or
/// a `Radius.circular` of a number.
final class HardcodedRadius extends HardcodedNumbers {
  /// The radius written as [node], with [literals].
  const HardcodedRadius(super.node, {required super.literals});

  @override
  ThemePart get part => ThemePart.radii;
}

/// An `EdgeInsets` or an `EdgeInsetsDirectional` of numbers, such as
/// `EdgeInsets.all(16)`: a padding of the layout when one gives the same
/// sides, else its numbers read from the spaces.
final class HardcodedPadding extends HardcodedNumbers {
  /// The padding written as [node], with [literals].
  const HardcodedPadding(super.node, {required super.literals});

  @override
  ThemePart get part => ThemePart.spacing;

  /// The name of the padding of the layout of [package] that gives the
  /// same sides, or `null` when none does.
  String? layoutNameIn(Folder package) {
    final insets = ThemeInsets.of(node);
    return insets == null ? null : ThemeLayout.of(package).nameOf(insets);
  }

  @override
  String suggestionIn({required Folder? package, required String content}) {
    final layout = package == null ? null : layoutNameIn(package);
    return layout != null ? 'Use Theme.layout.$layout' : super.suggestionIn(package: package, content: content);
  }
}

/// The `width:` of a `BorderSide` or of a `Border.all`, a number.
final class HardcodedBorder extends HardcodedNumbers {
  /// The border written as [node], with [literals].
  const HardcodedBorder(super.node, {required super.literals});

  @override
  ThemePart get part => ThemePart.borders;
}

/// An opacity between 0 and 1, both left out: the `opacity:` of an
/// `Opacity`, the `alpha:` of `withValues` or the opacity of `withOpacity`.
final class HardcodedOpacity extends HardcodedNumbers {
  /// The opacity written as [node], with [literals].
  const HardcodedOpacity(super.node, {required super.literals});

  @override
  ThemePart get part => ThemePart.opacities;
}

/// The `size:` of an icon, the generated `Icon` or a `RawIcon`, a number.
final class HardcodedIconSize extends HardcodedNumbers {
  /// The size written as [node], with [literals].
  const HardcodedIconSize(super.node, {required super.literals});

  @override
  ThemePart get part => ThemePart.sizes;

  @override
  String get themeRead => 'Theme.sizes.<icon sizes>';

  @override
  ThemeNumbers numbersIn(Folder package) => ThemeNumbers.ofIconSizes(package);
}
