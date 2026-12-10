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

import 'package:fiber_app_lints/src/fixes/theme/convert_to_arrow_getter.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_value_getter.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/editor_fix.dart';
import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeValueGetterTest);
  });
}

/// `radii.dart` with [members] in `Radii`.
String _radii(String members) =>
    "import 'package:fiber_app/theme/mobile.dart';\n\nfinal class Radii extends FiberRadii {\n  const Radii();\n\n$members}\n";

@reflectiveTest
final class ThemeValueGetterTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemeValueGetter();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aField() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radii('  final double small = 4;\n'),
    at: <String>['double ^small^ ='],
  );

  Future<void> test_aBlockBody() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radii('  double get small {\n    return 4;\n  }\n'),
    at: <String>['get ^small^ {'],
  );

  Future<void> test_aFileOutsideTheTheme() => assertInFile(
    file: 'src/common/extensions/corner.dart',
    code: 'final class Corner {\n  const Corner();\n\n  final double small = 4;\n}\n',
  );

  Future<void> test_fixConvertsASingleReturn() async {
    // Arrange
    await assertInFile(
      file: themeFile('radii.dart'),
      code: _radii('  double get small {\n    return 4;\n  }\n'),
      at: <String>['get ^small^ {'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: ConvertToArrowGetter.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], _radii('  double get small => 4;\n'));
  }

  Future<void> test_fixLeavesSeveralStatements() async {
    // Arrange
    await assertInFile(
      file: themeFile('radii.dart'),
      code: _radii('  double get small {\n    const base = 2;\n    return base * 2;\n  }\n'),
      at: <String>['get ^small^ {'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: ConvertToArrowGetter.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }
}
