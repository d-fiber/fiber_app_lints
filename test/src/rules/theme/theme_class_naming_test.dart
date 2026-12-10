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

import 'package:fiber_app_lints/src/fixes/theme/rename_theme_class.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_class_naming.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/editor_fix.dart';
import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeClassNamingTest);
  });
}

/// The import of every file of the theme.
const String _import = "import 'package:fiber_app/theme/mobile.dart';\n\n";

/// `colors.dart` with a group of colors [group] given by `feedback`.
String _colorsWith(String group) => (themeFiles['colors.dart'] ?? '').replaceAll('FeedbackColors', group);

@reflectiveTest
final class ThemeClassNamingTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemeClassNaming();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aPartWithThePrefixOfTheApp() => assertInFile(
    file: themeFile('spacing.dart'),
    code: '${_import}final class AppSpacing extends FiberSpacing {\n  const AppSpacing();\n}\n',
    at: <String>['final class ^AppSpacing^'],
  );

  Future<void> test_aPartWithAFamily() async {
    // Arrange
    final code = '${_import}final class MobileRadii extends FiberRadii {\n  const MobileRadii();\n}\n';

    // Assert
    await assertInFile(file: themeFile('radii.dart'), code: code, at: <String>['final class ^MobileRadii^']);
    expect(result.diagnostics.single.message, contains("should be named 'Radii'"));
  }

  Future<void> test_aGroupWithoutColors() async {
    // Act
    await assertInFile(
      file: themeFile('colors.dart'),
      code: _colorsWith('Feedback'),
      at: <String>['class ^Feedback^ {'],
    );

    // Assert
    expect(result.diagnostics.single.message, contains("should be named 'FeedbackColors'"));
  }

  Future<void> test_aGroupWithASystem() async {
    // Act
    await assertInFile(
      file: themeFile('colors.dart'),
      code: _colorsWith('IosFeedbackColors'),
      at: <String>['class ^IosFeedbackColors^ {'],
    );

    // Assert
    expect(result.diagnostics.single.message, contains("should be named 'FeedbackColors'"));
  }

  Future<void> test_aGroupOfTheAppBar() =>
      assertInFile(file: themeFile('colors.dart'), code: _colorsWith('AppBarColors'));

  Future<void> test_aClassOutsideTheTheme() => assertInFile(
    file: 'src/common/extensions/app_colors.dart',
    code: 'final class AppColors {\n  const AppColors();\n}\n',
  );

  Future<void> test_fixRenamesTheClassInEveryFile() async {
    // Arrange
    writeTheme(except: <String>['spacing.dart']);
    final theme = '$testPackageLibPath/${themeFile('theme.dart')}';
    newFile(theme, (themeFiles['theme.dart'] ?? '').replaceAll('Spacing', 'AppSpacing'));
    await assertInFile(
      file: themeFile('spacing.dart'),
      code: '${_import}final class AppSpacing extends FiberSpacing {\n  const AppSpacing();\n}\n',
      at: <String>['final class ^AppSpacing^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: RenameThemeClass.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], '${_import}final class Spacing extends FiberSpacing {\n  const Spacing();\n}\n');
    expect(files[theme], themeFiles['theme.dart']);
  }

  Future<void> test_aGroupNamedOnlyAfterTheAppOrAFamily() async {
    for (final name in <String>['AppColors', 'MobileColors', 'WebColors', 'IosColors']) {
      // Act
      await assertInFile(file: themeFile('colors.dart'), code: _colorsWith(name), at: <String>['class ^$name^ {']);

      // Assert
      expect(result.diagnostics.single.message, contains('should be named after what it colors'));
    }
  }

  Future<void> test_aGroupEndingWithColor() async {
    // Act
    await assertInFile(
      file: themeFile('colors.dart'),
      code: _colorsWith('FeedbackColor'),
      at: <String>['class ^FeedbackColor^ {'],
    );

    // Assert
    expect(result.diagnostics.single.message, contains("should be named 'FeedbackColors'"));
  }

  Future<void> test_aGroupOfTheWebView() =>
      assertInFile(file: themeFile('colors.dart'), code: _colorsWith('WebViewColors'));

  Future<void> test_aPrivateGroup() =>
      assertInFile(file: themeFile('colors.dart'), code: _colorsWith('_FeedbackColors'));

  Future<void> test_fixIsNotOfferedWithoutAName() async {
    // Arrange
    await assertInFile(
      file: themeFile('colors.dart'),
      code: _colorsWith('MobileColors'),
      at: <String>['class ^MobileColors^ {'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: RenameThemeClass.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixIsNotOfferedWhenTheNameIsTaken() async {
    // Arrange
    final code = '${_colorsWith('IosFeedbackColors')}\nfinal class FeedbackColors {\n  const FeedbackColors();\n}\n';
    await assertInFile(file: themeFile('colors.dart'), code: code, at: <String>['class ^IosFeedbackColors^ {']);

    // Act
    final files = await EditorFix(result).apply(factory: RenameThemeClass.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixRenamesOnlyTheClassAndItsReferences() async {
    // Arrange
    writeTheme(except: <String>['spacing.dart']);
    final theme = '$testPackageLibPath/${themeFile('theme.dart')}';
    newFile(theme, (themeFiles['theme.dart'] ?? '').replaceAll('Spacing', 'AppSpacing'));
    const legacy = 'final class AppSpacing {\n  const AppSpacing();\n}\n';
    final legacyPath = newFile('$testPackageLibPath/src/features/legacy/legacy.dart', legacy).path;
    const local = 'void main() {\n  const AppSpacing = 1;\n  print(AppSpacing);\n}\n';
    final localPath = newFile('$testPackageRootPath/test/legacy_test.dart', local).path;
    await assertInFile(
      file: themeFile('spacing.dart'),
      code:
          '$_import/// The spaces, see [AppSpacing].\n'
          'final class AppSpacing extends FiberSpacing {\n  const AppSpacing();\n}\n',
      at: <String>['final class ^AppSpacing^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: RenameThemeClass.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      '$_import/// The spaces, see [Spacing].\nfinal class Spacing extends FiberSpacing {\n  const Spacing();\n}\n',
    );
    expect(files[theme], themeFiles['theme.dart']);
    expect(files.containsKey(legacyPath), isFalse);
    expect(files.containsKey(localPath), isFalse);
  }

  Future<void> test_aGroupOfSizesWithoutSizes() async {
    // Act
    await assertInFile(
      file: themeFile('sizes.dart'),
      code: (themeFiles['sizes.dart'] ?? '').replaceAll('ControlSizes', 'Control'),
      at: <String>['class ^Control^ {'],
    );

    // Assert
    expect(result.diagnostics.single.message, contains("should be named 'ControlSizes'"));
  }
}
