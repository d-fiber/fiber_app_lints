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

import 'package:fiber_app_lints/src/analysis/theme/name_words.dart';
import 'package:fiber_app_lints/src/rules/theme/no_platform_value_in_theme.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoPlatformValueInThemeTest);
  });

  group('NameWords.find', () {
    test('finds a system written in any case, alone or in two words', () {
      // Act
      final found = <String?>[
        for (final name in const <String>['iosTarget', 'iOSTarget', 'androidHeight', 'macOSGutter', 'webPadding'])
          NameWords.find(name: name, words: NameWords.platforms),
      ];

      // Assert
      expect(found, <String>['ios', 'ios', 'android', 'macos', 'web']);
    });

    test('finds no system inside another word', () {
      // Act
      final found = <String?>[
        for (final name in const <String>['website', 'windowsill', 'radios', 'padding'])
          NameWords.find(name: name, words: NameWords.platforms),
      ];

      // Assert
      expect(found, everyElement(isNull));
    });
  });
}

/// `interaction.dart` with [member] added.
String _interactionWith(String member) =>
    (themeFiles['interaction.dart'] ?? '').replaceFirst('const Interaction();', 'const Interaction();\n\n  $member');

/// `fonts.dart` with [member] added.
String _fontsWith(String member) =>
    (themeFiles['fonts.dart'] ?? '').replaceFirst('const Fonts();', 'const Fonts();\n\n  $member');

@reflectiveTest
final class NoPlatformValueInThemeTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = NoPlatformValueInTheme();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aCheckOfThePlatform() => assertInFile(
    file: themeFile('interaction.dart'),
    code: _interactionWith('bool get isIos => platform == FiberPlatform.ios;'),
    at: <String>['=> ^platform^ ==', '== ^FiberPlatform^.', 'bool get ^isIos^'],
  );

  Future<void> test_aNameWithASystem() => assertInFile(
    file: themeFile('spacing.dart'),
    code: (themeFiles['spacing.dart'] ?? '').replaceFirst('double get padding', 'double get androidPadding'),
    at: <String>['^androidPadding^'],
  );

  Future<void> test_aFontWrittenForEachSystem() => assertInFile(
    file: themeFile('fonts.dart'),
    code: _fontsWith('TextStyle get caption1 => const ThemeFont(android: Font(size: 12), ios: Font(size: 13)).style;'),
  );

  Future<void> test_aFontChosenByACheckOfThePlatform() => assertInFile(
    file: themeFile('fonts.dart'),
    code: _fontsWith(
      'TextStyle get caption1 => FiberPlatform.ios.index == 1 ? const ThemeFont.all(Font(size: 12)).style : body1;',
    ),
    at: <String>['=> ^FiberPlatform^.'],
  );

  Future<void> test_aCheckOfThePlatformInsideAFontWrittenForEachSystem() => assertInFile(
    file: themeFile('fonts.dart'),
    code: _fontsWith(
      'TextStyle get caption1 => ThemeFont(\n'
      '    android: FiberPlatform.ios.index == 1 ? const Font(size: 12) : const Font(size: 13),\n'
      '    ios: const Font(size: 13),\n'
      '  ).style;',
    ),
    at: <String>['android: ^FiberPlatform^.'],
  );

  Future<void> test_aFontNamedAfterASystem() => assertInFile(
    file: themeFile('fonts.dart'),
    code: _fontsWith('TextStyle get iosTitle => const ThemeFont.all(Font(size: 34)).style;'),
    at: <String>['TextStyle get ^iosTitle^'],
  );

  Future<void> test_aFileOutsideTheTheme() =>
      assertInFile(file: 'src/common/extensions/gutter.dart', code: 'const double iosGutter = 8;\n');
}
