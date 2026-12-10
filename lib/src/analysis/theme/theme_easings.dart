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

/// The curve an expression writes, whatever its spelling, so that
/// `const Cubic(0.2, 0, 0, 1)` and `Cubic(0.2, 0.0, 0, 1.0)` give the same
/// key, and `Curves.easeIn` the key of one curve of Flutter.
///
/// ```dart
/// ThemeCurve.keyOf(expression); // Cubic(0.2, 0, 0, 1) for const Cubic(0.2, 0.0, 0, 1)
/// ```
final class ThemeCurve {
  const ThemeCurve._();

  /// The key of the curve [expression] writes: a `Cubic` of four numbers,
  /// or a constant of `Curves`, or `null` for any other expression. The
  /// file may be resolved or only parsed: a `Cubic(...)` without `const`
  /// is then a call.
  static String? keyOf(Expression expression) {
    final written = expression.unParenthesized;
    if (written is PrefixedIdentifier && written.prefix.name == 'Curves') return 'Curves.${written.identifier.name}';
    final arguments = switch (written) {
      InstanceCreationExpression(:final constructorName, :final argumentList)
          when constructorName.name == null && constructorName.type.name.lexeme == 'Cubic' =>
        argumentList,
      MethodInvocation(:final target, :final methodName, :final argumentList)
          when target == null && methodName.name == 'Cubic' =>
        argumentList,
      _ => null,
    };
    if (arguments == null || arguments.arguments.length != 4) return null;
    final numbers = <String>[
      for (final argument in arguments.arguments)
        if (ThemeValues.numberIn(argument.argumentExpression) case final num number) _shown(number),
    ];
    return numbers.length == 4 ? 'Cubic(${numbers.join(', ')})' : null;
  }

  /// [number] as the key writes it: `0` for `0.0`, `0.2` for `0.2`.
  static String _shown(num number) => number == number.truncate() ? '${number.truncate()}' : '$number';
}

/// An easing of the theme: its name and the key of its curve.
final class ThemeEasing {
  /// The name of the getter, such as `standard`.
  final String name;

  /// The key of its curve, as [ThemeCurve.keyOf] gives it.
  final String curve;

  /// The easing [name], which gives [curve].
  const ThemeEasing({required this.name, required this.curve});
}

/// The easings of the theme of an app, read from `easings.dart`, for the
/// rules that suggest an easing of the theme for a curve written in a
/// screen.
///
/// ```dart
/// ThemeEasings.of(app).nameOf(ThemeCurve.keyOf(expression)!); // standard
/// ```
final class ThemeEasings {
  /// The easings, in the order they are written.
  final List<ThemeEasing> values;

  /// The [values] of the easings.
  const ThemeEasings(this.values);

  static final Map<String, _Read> _cache = <String, _Read>{};

  /// The easings of [package], none when its file cannot be read. The file
  /// is read again only when it changes.
  factory ThemeEasings.of(Folder package) {
    final context = package.provider.pathContext;
    final file = package.provider.getFile(
      context.joinAll(<String>[package.path, ...ThemePart.easings.path.split('/')]),
    );
    final stamp = _stampOf(file);
    final key = '${identityHashCode(package.provider)}:${file.path}';
    final cached = _cache[key];
    if (cached != null && cached.stamp == stamp) return cached.easings;
    final easings = _read(file);
    _cache[key] = _Read(stamp: stamp, easings: easings);
    return easings;
  }

  static ThemeEasings _read(File file) {
    final code = CodeNames.read(file);
    if (code == null) return const ThemeEasings(<ThemeEasing>[]);
    final unit = parseString(content: code, throwIfDiagnostics: false).unit;
    final declaration = ThemePart.easings.classIn(unit);
    if (declaration == null) return const ThemeEasings(<ThemeEasing>[]);
    return ThemeEasings(<ThemeEasing>[
      for (final getter in ThemeValues.gettersOf(declaration))
        if (ThemeValues.valueOf(getter) case final Expression value)
          if (ThemeCurve.keyOf(value) case final String curve) ThemeEasing(name: getter.name.lexeme, curve: curve),
    ]);
  }

  static int _stampOf(File file) {
    try {
      return file.exists ? file.modificationStamp : -1;
    } on FileSystemException {
      return -1;
    }
  }

  /// The name of the first easing whose curve is [curve], or `null` when
  /// none is.
  String? nameOf(String curve) {
    for (final value in values) {
      if (value.curve == curve) return value.name;
    }
    return null;
  }
}

/// The easings read from their file, and the state of the file.
final class _Read {
  final int stamp;
  final ThemeEasings easings;

  const _Read({required this.stamp, required this.easings});
}
