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

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/code/code_names.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_values.dart';

/// The four sides of an `EdgeInsets` or an `EdgeInsetsDirectional` written
/// with numbers, whatever its constructor, so that `EdgeInsets.all(16)` and
/// `EdgeInsets.symmetric(horizontal: 16, vertical: 16)` are the same
/// padding.
///
/// ```dart
/// ThemeInsets.of(expression)?.sides; // [16, 16, 16, 16] for EdgeInsets.all(16)
/// ```
final class ThemeInsets {
  /// Whether the sides are the start and the end of the text rather than
  /// its left and its right.
  final bool isDirectional;

  /// The left (or start), top, right (or end) and bottom sides.
  final List<num> sides;

  const ThemeInsets._({required this.isDirectional, required this.sides});

  /// The padding [expression] writes, or `null` when it is no
  /// `EdgeInsets` or `EdgeInsetsDirectional` written with numbers only. The
  /// file may be resolved or only parsed: `EdgeInsets.all(16)` without
  /// `const` is then a call, and `const EdgeInsets.all(16)` reads `all` as a
  /// class of a prefix `EdgeInsets`.
  static ThemeInsets? of(Expression expression) {
    final written = expression.unParenthesized;
    String? type;
    String? constructor;
    ArgumentList? arguments;
    switch (written) {
      case InstanceCreationExpression(:final constructorName, :final argumentList):
        final named = constructorName.type;
        final prefix = named.importPrefix;
        final isParsedAsPrefix = constructorName.name == null && prefix != null;
        type = isParsedAsPrefix ? prefix.name.lexeme : named.name.lexeme;
        constructor = isParsedAsPrefix ? named.name.lexeme : constructorName.name?.name;
        arguments = argumentList;
      case MethodInvocation(:final target, :final methodName, :final argumentList) when target is SimpleIdentifier:
        type = target.name;
        constructor = methodName.name;
        arguments = argumentList;
      case PrefixedIdentifier(:final prefix, :final identifier):
        type = prefix.name;
        constructor = identifier.name;
      default:
        return null;
    }
    if (type != 'EdgeInsets' && type != 'EdgeInsetsDirectional') return null;
    final isDirectional = type == 'EdgeInsetsDirectional';
    final start = isDirectional ? 'start' : 'left';
    final end = isDirectional ? 'end' : 'right';
    final positional = <num>[];
    final named = <String, num>{};
    for (final Argument argument in <Argument>[...?arguments?.arguments]) {
      final number = ThemeValues.numberIn(argument.argumentExpression);
      if (number == null) return null;
      if (argument is NamedArgument) {
        named[argument.name.lexeme] = number;
      } else {
        positional.add(number);
      }
    }
    final sides = switch (constructor) {
      'zero' => <num>[0, 0, 0, 0],
      'all' when positional.length == 1 => <num>[for (var side = 0; side < 4; side++) positional.single],
      'symmetric' => <num>[
        named['horizontal'] ?? 0,
        named['vertical'] ?? 0,
        named['horizontal'] ?? 0,
        named['vertical'] ?? 0,
      ],
      'only' => <num>[named[start] ?? 0, named['top'] ?? 0, named[end] ?? 0, named['bottom'] ?? 0],
      'fromLTRB' || 'fromSTEB' when positional.length == 4 => positional,
      _ => null,
    };
    return sides == null ? null : ThemeInsets._(isDirectional: isDirectional, sides: sides);
  }

  /// Whether [other] gives the same padding.
  bool isSameAs(ThemeInsets other) {
    if (isDirectional != other.isDirectional) return false;
    for (var side = 0; side < 4; side++) {
      if (sides[side] != other.sides[side]) return false;
    }
    return true;
  }
}

/// A padding of the layout of the theme: its name and its sides.
final class LayoutInsets {
  /// The name of the getter, such as `page`.
  final String name;

  /// The padding it gives.
  final ThemeInsets insets;

  /// The padding [name], which gives [insets].
  const LayoutInsets({required this.name, required this.insets});
}

/// The paddings of the layout of the theme of an app, read from
/// `layout.dart`, for the rules that suggest a value of the layout for a
/// padding written in a screen.
///
/// ```dart
/// ThemeLayout.of(app).nameOf(ThemeInsets.of(expression)!); // page
/// ```
final class ThemeLayout {
  /// The paddings, in the order they are written.
  final List<LayoutInsets> values;

  /// The [values] of the layout.
  const ThemeLayout(this.values);

  static final Map<String, _Read> _cache = <String, _Read>{};

  /// The paddings of the layout of [package], none when its file cannot be
  /// read. The file is read again only when it changes.
  factory ThemeLayout.of(Folder package) {
    final context = package.provider.pathContext;
    final file = package.provider.getFile(context.joinAll(<String>[package.path, ...ThemePart.layout.path.split('/')]));
    final stamp = _stampOf(file);
    final key = '${identityHashCode(package.provider)}:${file.path}';
    final cached = _cache[key];
    if (cached != null && cached.stamp == stamp) return cached.layout;
    final layout = _read(file);
    _cache[key] = _Read(stamp: stamp, layout: layout);
    return layout;
  }

  static ThemeLayout _read(File file) {
    final code = CodeNames.read(file);
    if (code == null) return const ThemeLayout(<LayoutInsets>[]);
    final unit = parseString(content: code, throwIfDiagnostics: false).unit;
    final declaration = ThemePart.layout.classIn(unit);
    if (declaration == null) return const ThemeLayout(<LayoutInsets>[]);
    return ThemeLayout(<LayoutInsets>[
      for (final getter in ThemeValues.gettersOf(declaration))
        if (ThemeValues.valueOf(getter) case final Expression value)
          if (ThemeInsets.of(value) case final ThemeInsets insets)
            LayoutInsets(name: getter.name.lexeme, insets: insets),
    ]);
  }

  static int _stampOf(File file) {
    try {
      return file.exists ? file.modificationStamp : -1;
    } on FileSystemException {
      return -1;
    }
  }

  /// The name of the first padding that gives [insets], or `null` when
  /// none does.
  String? nameOf(ThemeInsets insets) {
    for (final value in values) {
      if (value.insets.isSameAs(insets)) return value.name;
    }
    return null;
  }
}

/// The layout read from its file, and the state of the file.
final class _Read {
  final int stamp;
  final ThemeLayout layout;

  const _Read({required this.stamp, required this.layout});
}
