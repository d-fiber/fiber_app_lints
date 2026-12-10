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

import 'package:fiber_app_lints/src/analysis/project/app_only_rule.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_files_in_common_theme.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeFilesInCommonThemeTest);
    defineReflectiveTests(ThemeFilesInCommonThemeOutsideAnAppTest);
  });
}

/// The start of an app.
const String _main = 'void main() {}\n';

/// Writes every file of the theme in the package under test.
void _writeTheme(AppRuleTest test) {
  for (final name in ThemeFilesInCommonTheme.files) {
    test.newFile('${test.testPackageRootPath}/${ThemeFilesInCommonTheme.folder}/$name', 'final class Part {}\n');
  }
}

@reflectiveTest
final class ThemeFilesInCommonThemeTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ThemeFilesInCommonTheme();
    super.setUp();
    _writeTheme(this);
  }

  Future<void> test_everyFileOfTheTheme() => assertInFile(file: 'main.dart', code: _main);

  Future<void> test_noFolderOfTheTheme() async {
    // Arrange
    deleteFolder('$testPackageRootPath/${ThemeFilesInCommonTheme.folder}');
    final file = newFile('$testPackageLibPath/main.dart', _main);

    // Assert
    await assertDiagnosticsInFile(file.path, [
      lint(
        0,
        4,
        messageContainsAll: <String>[
          'borders.dart, colors.dart, durations.dart, easings.dart, fonts.dart, interaction.dart, layout.dart, '
              'opacities.dart, radii.dart, shadows.dart, sizes.dart, spacing.dart, theme.dart and transitions.dart in '
              'lib/src/common/theme/',
        ],
        correctionContains: 'as fiber create does',
      ),
    ]);
  }

  Future<void> test_oneFileMissing() async {
    // Arrange
    deleteFile('$testPackageRootPath/${ThemeFilesInCommonTheme.folder}/radii.dart');
    final file = newFile('$testPackageLibPath/main.dart', _main);

    // Assert
    await assertDiagnosticsInFile(file.path, [
      lint(0, 4, messageContainsAll: <String>['The theme of the app has no radii.dart in lib/src/common/theme/.']),
    ]);
  }

  Future<void> test_twoFilesMissing() async {
    // Arrange
    deleteFile('$testPackageRootPath/${ThemeFilesInCommonTheme.folder}/colors.dart');
    deleteFile('$testPackageRootPath/${ThemeFilesInCommonTheme.folder}/theme.dart');
    final file = newFile('$testPackageLibPath/main.dart', _main);

    // Assert
    await assertDiagnosticsInFile(file.path, [
      lint(0, 4, messageContainsAll: <String>['no colors.dart and theme.dart in']),
    ]);
  }

  Future<void> test_noLayoutNorTransitions() async {
    // Arrange
    deleteFile('$testPackageRootPath/${ThemeFilesInCommonTheme.folder}/layout.dart');
    deleteFile('$testPackageRootPath/${ThemeFilesInCommonTheme.folder}/transitions.dart');
    final file = newFile('$testPackageLibPath/main.dart', _main);

    // Assert
    await assertDiagnosticsInFile(file.path, [
      lint(0, 4, messageContainsAll: <String>['no layout.dart and transitions.dart in']),
    ]);
  }

  Future<void> test_aFileNamedWithAnotherCase() async {
    // Arrange
    deleteFile('$testPackageRootPath/${ThemeFilesInCommonTheme.folder}/radii.dart');
    newFile('$testPackageRootPath/${ThemeFilesInCommonTheme.folder}/Radii.dart', 'final class Part {}\n');
    final file = newFile('$testPackageLibPath/main.dart', _main);

    // Assert
    await assertDiagnosticsInFile(file.path, [
      lint(0, 4, messageContainsAll: <String>['The theme of the app has no radii.dart in lib/src/common/theme/.']),
    ]);
  }

  Future<void> test_aFileOfTheThemeInAnotherFolder() {
    // Arrange
    deleteFile('$testPackageRootPath/${ThemeFilesInCommonTheme.folder}/fonts.dart');
    newFile('$testPackageLibPath/src/common/fonts.dart', 'final class Fonts {}\n');

    // Assert
    return assertInFile(file: 'main.dart', code: _main, at: <String>['^void^ main']);
  }

  Future<void> test_anEmptyMain() {
    // Arrange
    deleteFolder('$testPackageRootPath/${ThemeFilesInCommonTheme.folder}');

    // Assert
    return assertInFile(file: 'main.dart', code: '', at: <String>['^^']);
  }

  Future<void> test_anotherFileOfTheApp() {
    // Arrange
    deleteFolder('$testPackageRootPath/${ThemeFilesInCommonTheme.folder}');
    newFile('$testPackageLibPath/main.dart', _main);

    // Assert
    return assertInFile(file: 'src/features/home/home_view.dart', code: 'final class HomeView {}\n');
  }

  Future<void> test_aGeneratedFile() {
    // Arrange
    deleteFolder('$testPackageRootPath/${ThemeFilesInCommonTheme.folder}');
    newFile('$testPackageLibPath/main.dart', _main);

    // Assert
    return assertInFile(file: 'gen/app/routes.g.dart', code: 'final class Routes {}\n');
  }

  Future<void> test_aMainInTheTests() async {
    // Arrange
    deleteFolder('$testPackageRootPath/${ThemeFilesInCommonTheme.folder}');
    final file = newFile('$testPackageRootPath/test/main.dart', _main);

    // Assert
    await assertDiagnosticsInFile(file.path, []);
  }
}

@reflectiveTest
final class ThemeFilesInCommonThemeOutsideAnAppTest extends AppRuleTest {
  @override
  void setUp() {
    rule = AppOnlyRule(ThemeFilesInCommonTheme());
    super.setUp();
  }

  Future<void> test_aPackageWithFiberApp() => assertInFile(file: 'main.dart', code: _main, at: <String>['^void^ main']);

  Future<void> test_aPackageWithoutFiberApp() {
    // Arrange
    dependOnFiberApp(false);

    // Assert
    return assertInFile(file: 'main.dart', code: _main);
  }
}
