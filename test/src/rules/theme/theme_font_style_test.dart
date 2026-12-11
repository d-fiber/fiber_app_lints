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

import 'package:fiber_app_lints/src/rules/theme/theme_font_style.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeFontStyleTest);
  });
}

/// `fonts.dart` with the style of `body1` written as [style].
String _body1As(String style) => (themeFiles['fonts.dart'] ?? '').replaceFirst(
  'TextStyle get body1 =>\n      const ThemeFont.all(Font(size: 18, weight: FontWeight.w400, height: 24 / 18, letterSpacing: 0)).style;',
  'TextStyle get body1 => $style;',
);

@reflectiveTest
final class ThemeFontStyleTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemeFontStyle();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aFontWrittenForEachSystem() => assertInFile(
    file: themeFile('fonts.dart'),
    code: _body1As(
      'const ThemeFont(android: Font(size: 18, weight: FontWeight.w400, height: null, letterSpacing: 0), ios: Font(size: 17, weight: FontWeight.w400, height: null, letterSpacing: 0)).style',
    ),
  );

  Future<void> test_aTextStyle() => assertInFile(
    file: themeFile('fonts.dart'),
    code: _body1As("const TextStyle(fontSize: 18, fontFamily: 'Inter')"),
    at: <String>["=> ^const TextStyle(fontSize: 18, fontFamily: 'Inter')^;"],
  );

  Future<void> test_aTextStyleAsAShorthand() => assertInFile(
    file: themeFile('fonts.dart'),
    code: _body1As('const .new(fontSize: 18)'),
    at: <String>['=> ^const .new(fontSize: 18)^;'],
  );

  Future<void> test_aStyleNoThemeFontGives() => assertInFile(
    file: themeFile('fonts.dart'),
    code: '${_body1As('_inter()')}\nTextStyle _inter() => const TextStyle(fontSize: 18);\n',
    at: <String>['body1 => ^_inter()^;', '=> ^const TextStyle(fontSize: 18)^;'],
  );

  Future<void> test_aStyleDerivedFromAThemeFont() => assertInFile(
    file: themeFile('fonts.dart'),
    code: _body1As(
      'const ThemeFont.all(Font(size: 18, weight: FontWeight.w400, height: null, letterSpacing: 0)).style.copyWith(fontSize: 17)',
    ),
  );

  Future<void> test_aFamilyWrittenAsAString() => assertInFile(
    file: themeFile('fonts.dart'),
    code: _body1As("title1.copyWith(fontFamily: 'Inter')"),
    at: <String>["copyWith(^fontFamily: 'Inter'^)"],
  );

  Future<void> test_aStyleDerivedFromAnotherOne() =>
      assertInFile(file: themeFile('fonts.dart'), code: _body1As('title1.copyWith(fontSize: 18)'));

  Future<void> test_aFamilyGivenAsAConstant() => assertInFile(
    file: themeFile('fonts.dart'),
    code:
        '${_body1As("const ThemeFont.all(Font(size: 18, weight: FontWeight.w400, height: null, letterSpacing: 0)).style;\n\n  TextStyle get other => body1.copyWith(fontFamily: _family)")}'
        "\nconst String _family = 'Inter';\n",
    at: <String>['^fontFamily: _family^'],
  );

  Future<void> test_aFallbackAndAPackage() => assertInFile(
    file: themeFile('fonts.dart'),
    code: _body1As(
      'const ThemeFont.all(Font(size: 18, weight: FontWeight.w400, height: null, letterSpacing: 0)).style;\n\n'
      "  TextStyle get other => body1.copyWith(fontFamilyFallback: <String>['Inter'], package: 'brand')",
    ),
    at: <String>["^fontFamilyFallback: <String>['Inter']^", "^package: 'brand'^"],
  );

  Future<void> test_aStyleMergedIntoAnotherOne() => assertInFile(
    file: themeFile('fonts.dart'),
    code: _body1As(
      'const ThemeFont.all(Font(size: 18, weight: FontWeight.w400, height: null, letterSpacing: 0)).style;\n\n'
      '  TextStyle get link => body1.merge(const TextStyle(decoration: TextDecoration.underline))',
    ),
  );
}
