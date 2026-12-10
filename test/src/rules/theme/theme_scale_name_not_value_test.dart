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

import 'package:fiber_app_lints/src/rules/theme/theme_scale_name_not_value.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeScaleNameNotValueTest);
  });
}

@reflectiveTest
final class ThemeScaleNameNotValueTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemeScaleNameNotValue();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aSpaceNamedAfterItsNumber() => assertInFile(
    file: themeFile('spacing.dart'),
    code: (themeFiles['spacing.dart'] ?? '').replaceFirst('double get medium', 'double get size16'),
    at: <String>['^size16^'],
  );

  Future<void> test_aRadiusAndADurationNamedAfterTheirNumber() async {
    // Assert
    await assertInFile(
      file: themeFile('radii.dart'),
      code: (themeFiles['radii.dart'] ?? '').replaceFirst('double get medium', 'double get radius8'),
      at: <String>['^radius8^'],
    );
    await assertInFile(
      file: themeFile('durations.dart'),
      code: (themeFiles['durations.dart'] ?? '').replaceFirst('Duration get normal', 'Duration get d300'),
      at: <String>['^d300^'],
    );
  }

  Future<void> test_theLayoutIsNoScale() => assertInFile(
    file: themeFile('layout.dart'),
    code: (themeFiles['layout.dart'] ?? '').replaceFirst('EdgeInsets get content', 'EdgeInsets get inset10'),
  );

  Future<void> test_theRanksOfTheFonts() =>
      assertInFile(file: themeFile('fonts.dart'), code: themeFiles['fonts.dart'] ?? '');

  Future<void> test_theRanksOfAnX() => assertInFile(
    file: themeFile('spacing.dart'),
    code: (themeFiles['spacing.dart'] ?? '').replaceFirst(
      'const Spacing();',
      'const Spacing();\n\n  double get x2Large => 80;\n\n  double get xl2 => 96;\n\n  double get h1 => 40;',
    ),
    at: <String>['get ^h1^'],
  );
}
