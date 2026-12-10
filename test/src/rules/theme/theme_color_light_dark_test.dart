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

import 'package:fiber_app_lints/src/rules/theme/theme_color_light_dark.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeColorLightDarkTest);
  });
}

/// `colors.dart` with the color of `error` written as [color].
String _errorAs(String color) => (themeFiles['colors.dart'] ?? '').replaceFirst(
  'Color get error => const ThemeColor(light: Color(0xFFE34F45), dark: Color(0xFFE34F45)).color;',
  'Color get error => $color;',
);

/// `interaction.dart` with [member] added, after [imports].
String _interactionWith({required String member, String imports = ''}) => (themeFiles['interaction.dart'] ?? '')
    .replaceFirst('const Interaction();', 'const Interaction();\n\n  $member')
    .replaceFirst(
      "import 'package:fiber_app/theme/mobile.dart';",
      "${imports}import 'package:fiber_app/theme/mobile.dart';",
    );

@reflectiveTest
final class ThemeColorLightDarkTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemeColorLightDark();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aRawColor() => assertInFile(
    file: themeFile('colors.dart'),
    code: _errorAs('const Color(0xFFE34F45)'),
    at: <String>['=> ^const Color(0xFFE34F45)^;'],
  );

  Future<void> test_aRawColorDerived() => assertInFile(
    file: themeFile('colors.dart'),
    code: _errorAs('const Color(0xFFE34F45).withAlpha(125)'),
    at: <String>['=> ^const Color(0xFFE34F45)^.'],
  );

  Future<void> test_aColorOfFlutter() => assertInFile(
    file: themeFile('interaction.dart'),
    code: _interactionWith(
      member: 'Color get selected => Colors.red;',
      imports: "import 'package:flutter/material.dart' show Colors;\n",
    ),
    at: <String>['=> ^Colors.red^;'],
  );

  Future<void> test_aColorOfFlutterThroughAPrefix() => assertInFile(
    file: themeFile('interaction.dart'),
    code: _interactionWith(
      member: 'Color get selected => material.Colors.red;',
      imports: "import 'package:flutter/material.dart' as material;\n",
    ),
    at: <String>['=> ^material.Colors.red^;'],
  );

  Future<void> test_aColorTheSameInBothModes() =>
      assertInFile(file: themeFile('colors.dart'), code: _errorAs('const ThemeColor.both(Color(0xFFE34F45)).color'));

  Future<void> test_aColorDerivedFromTheBrand() => assertInFile(
    file: themeFile('interaction.dart'),
    code: _interactionWith(member: 'Color get selected => brandAt(0.2);'),
  );
}
