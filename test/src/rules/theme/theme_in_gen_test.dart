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

import 'package:fiber_app_lints/src/rules/theme/theme_in_gen.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeInGenTest);
  });
}

@reflectiveTest
final class ThemeInGenTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemeInGen();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aPartOutOfTheGeneratedTheme() => assertInFile(
    file: 'src/common/theme/colors.dart',
    code: themeFiles['colors.g.dart'] ?? '',
    at: <String>['final class ^Colors^ extends'],
  );

  Future<void> test_aPartInAFeatureThroughAnAlias() => assertInFile(
    file: 'src/features/home/home_spacing.dart',
    code:
        "import 'package:fiber_app/theme/mobile.dart';\n\n"
        'typedef Base = BaseSpacing;\n\n'
        'final class HomeSpacing extends Base {\n'
        '  const HomeSpacing();\n'
        '}\n',
    at: <String>['final class ^HomeSpacing^ extends'],
  );

  Future<void> test_aGroupOfColorsOutOfTheGeneratedTheme() => assertInFile(
    file: 'src/common/widgets/chart_colors.dart',
    code: 'final class ChartColors {\n  const ChartColors();\n}\n',
  );

  Future<void> test_aClassNamedAfterAPartOfAnotherLibrary() => assertInFile(
    file: 'src/common/widgets/base_colors.dart',
    code: 'abstract base class BaseColors {}\n\nfinal class Colors extends BaseColors {}\n',
  );

  Future<void> test_mainWhenTheFormerFolderIsLeft() async {
    // Arrange
    newFile('$testPackageLibPath/src/common/theme/colors.dart', '');
    const code = 'void main() {}\n';

    // Act
    await assertInFile(file: 'main.dart', code: code, at: <String>['^void^ main']);

    // Assert
    expect(result.diagnostics.single.message, contains('The folder lib/src/common/theme/'));
    expect(result.diagnostics.single.correctionMessage, contains('fiber migrate'));
  }

  Future<void> test_mainWithTheGeneratedTheme() async {
    // Arrange
    writeTheme();

    // Assert
    await assertInFile(file: 'main.dart', code: 'void main() {}\n');
  }

  Future<void> test_anEmptyMainWhenTheFormerFolderIsLeft() async {
    // Arrange
    newFile('$testPackageLibPath/src/common/theme/colors.dart', '');

    // Assert
    await assertInFile(file: 'main.dart', code: '', at: <String>['^^']);
  }
}
