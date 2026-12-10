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

/// A value of a scale of the theme written as a number: its name and its
/// number, in microseconds for a duration.
final class ThemeNumber {
  /// The name of the getter, such as `medium`.
  final String name;

  /// The number it gives, such as `16`.
  final num value;

  /// Whether it overrides a getter of Fiber, which Fiber reads.
  final bool isOverride;

  /// The value [name], which gives [value].
  const ThemeNumber({required this.name, required this.value, required this.isOverride});
}

/// The values of a scale of the theme of an app written as numbers, read
/// from the file of the part, for the rules that suggest a value of the
/// theme for a number written in a screen.
///
/// ```dart
/// ThemeNumbers.of(package: app, part: ThemePart.spacing).nameOf(16); // medium
/// ```
final class ThemeNumbers {
  /// The values of the part, in the order they are written.
  final List<ThemeNumber> values;

  /// The [values] of a part.
  const ThemeNumbers(this.values);

  static final Map<String, _Read> _cache = <String, _Read>{};

  /// The values of [part] in the theme of [package], none when its file
  /// cannot be read. The file is read again only when it changes, so a
  /// screen with many numbers reads it once.
  factory ThemeNumbers.of({required Folder package, required ThemePart part}) =>
      _of(package: package, part: part, isIconSizes: false);

  /// The sizes of the group of icon sizes of the theme of [package], the
  /// class of `sizes.dart` that extends `FiberIconSizes`, each named as a
  /// screen reads it after `Theme.sizes`, such as `icon.small`; none when
  /// `Sizes` gives no such group.
  factory ThemeNumbers.ofIconSizes(Folder package) => _of(package: package, part: ThemePart.sizes, isIconSizes: true);

  static ThemeNumbers _of({required Folder package, required ThemePart part, required bool isIconSizes}) {
    final context = package.provider.pathContext;
    final file = package.provider.getFile(context.joinAll(<String>[package.path, ...part.path.split('/')]));
    final stamp = _stampOf(file);
    final key = '${identityHashCode(package.provider)}:${file.path}:$isIconSizes';
    final cached = _cache[key];
    if (cached != null && cached.stamp == stamp) return cached.numbers;
    final numbers = _read(file: file, part: part, isIconSizes: isIconSizes);
    _cache[key] = _Read(stamp: stamp, numbers: numbers);
    return numbers;
  }

  static ThemeNumbers _read({required File file, required ThemePart part, required bool isIconSizes}) {
    final code = CodeNames.read(file);
    if (code == null) return const ThemeNumbers(<ThemeNumber>[]);
    final unit = parseString(content: code, throwIfDiagnostics: false).unit;
    final declaration = part.classIn(unit);
    if (declaration == null) return const ThemeNumbers(<ThemeNumber>[]);
    if (isIconSizes) return _iconSizesIn(unit: unit, sizes: declaration);
    return ThemeNumbers(<ThemeNumber>[
      for (final getter in ThemeValues.gettersOf(declaration))
        if (ThemeValues.numberOf(getter) case final num value)
          ThemeNumber(name: getter.name.lexeme, value: value, isOverride: ThemeValues.isOverride(getter)),
    ]);
  }

  /// The sizes of the group of [unit] that extends `FiberIconSizes`, each
  /// named after the getter of [sizes] that creates the group.
  static ThemeNumbers _iconSizesIn({required CompilationUnit unit, required ClassDeclaration sizes}) {
    for (final declaration in unit.declarations.whereType<ClassDeclaration>()) {
      if (declaration.extendsClause?.superclass.name.lexeme != 'FiberIconSizes') continue;
      final group = declaration.namePart.typeName.lexeme;
      for (final getter in ThemeValues.gettersOf(sizes)) {
        final value = ThemeValues.valueOf(getter)?.unParenthesized;
        final created = switch (value) {
          InstanceCreationExpression(:final constructorName) => constructorName.type.name.lexeme,
          MethodInvocation(:final target, :final methodName) when target == null => methodName.name,
          _ => null,
        };
        if (created != group) continue;
        return ThemeNumbers(<ThemeNumber>[
          for (final size in ThemeValues.gettersOf(declaration))
            if (ThemeValues.numberOf(size) case final num number)
              ThemeNumber(
                name: '${getter.name.lexeme}.${size.name.lexeme}',
                value: number,
                isOverride: ThemeValues.isOverride(size),
              ),
        ]);
      }
    }
    return const ThemeNumbers(<ThemeNumber>[]);
  }

  static int _stampOf(File file) {
    try {
      return file.exists ? file.modificationStamp : -1;
    } on FileSystemException {
      return -1;
    }
  }

  /// The name of the first value that gives [value], one the app adds
  /// before one Fiber reads, or `null` when none does.
  String? nameOf(num value) {
    for (final isOverride in const <bool>[false, true]) {
      for (final number in values) {
        if (number.value == value && number.isOverride == isOverride) return number.name;
      }
    }
    return null;
  }
}

/// The values of a part read from its file, and the state of the file.
final class _Read {
  final int stamp;
  final ThemeNumbers numbers;

  const _Read({required this.stamp, required this.numbers});
}
