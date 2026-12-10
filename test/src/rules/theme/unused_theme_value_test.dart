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

import 'package:fiber_app_lints/src/fixes/theme/remove_unused_theme_value.dart';
import 'package:fiber_app_lints/src/rules/theme/unused_theme_value.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/editor_fix.dart';
import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnusedThemeValueTest);
  });
}

@reflectiveTest
final class UnusedThemeValueTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = UnusedThemeValue();
    super.setUp();
    writeTheme();
  }

  /// Writes a view whose `build` reads [reads].
  void readInAView(String reads) => newFile(
    '$testPackageLibPath/src/features/home/home_view.dart',
    "import '../../common/theme/theme.dart';\n\nfinal List<Object> reads = <Object>[$reads];\n",
  );

  Future<void> test_aStyleReadNowhere() =>
      assertInFile(file: themeFile('fonts.dart'), code: themeFiles['fonts.dart'] ?? '', at: <String>['get ^title1^']);

  Future<void> test_aStyleReadByItsText() {
    // Arrange
    readInAView('Text.title1("Tasks")');

    // Assert
    return assertInFile(file: themeFile('fonts.dart'), code: themeFiles['fonts.dart'] ?? '');
  }

  Future<void> test_aStyleReadOnlyByTheGeneratedWidgets() {
    // Arrange
    newFile(
      '$testPackageLibPath/gen/widgets/text/text.g.dart',
      'final class Text {\n  const Text.title1();\n}\n\nfinal Object style = Theme.fonts.title1;\n',
    );

    // Assert
    return assertInFile(
      file: themeFile('fonts.dart'),
      code: themeFiles['fonts.dart'] ?? '',
      at: <String>['get ^title1^'],
    );
  }

  Future<void> test_spacesReadThroughThemeAndGaps() {
    // Arrange
    readInAView(
      'Gap.small(), Separator.none(), Theme.spacing.medium, Theme.spacing.padding, Theme.spacing.pagePadding',
    );

    // Assert
    return assertInFile(
      file: themeFile('spacing.dart'),
      code: themeFiles['spacing.dart'] ?? '',
      at: <String>['get ^massive^'],
    );
  }

  Future<void> test_aPartReadWhole() {
    // Arrange
    readInAView('Theme.spacing');

    // Assert
    return assertInFile(file: themeFile('spacing.dart'), code: themeFiles['spacing.dart'] ?? '');
  }

  Future<void> test_aGroupOfColorsReadNowhere() async {
    // Arrange
    readInAView('Theme.colors.action.highlight');

    // Assert
    await assertInFile(
      file: themeFile('colors.dart'),
      code: themeFiles['colors.dart'] ?? '',
      at: <String>['FeedbackColors get ^feedback^'],
    );
    expect(result.diagnostics.single.message, 'Theme.colors.feedback is read by no file of lib/.');
  }

  Future<void> test_aColorReadByAnotherColor() {
    // Arrange
    readInAView('Theme.colors.feedback.error');
    final colors = (themeFiles['colors.dart'] ?? '').replaceFirst(
      'Color get highlight => primary.withAlpha(125);',
      'Color get highlight => primary.withAlpha(125);\n\n  Color get pressed => highlight.withAlpha(60);',
    );

    // Assert
    return assertInFile(file: themeFile('colors.dart'), code: colors, at: <String>['get ^pressed^']);
  }

  Future<void> test_fixRemovesTheValue() async {
    // Arrange
    readInAView(
      'Gap.small(), Separator.none(), Theme.spacing.medium, Theme.spacing.padding, Theme.spacing.pagePadding',
    );
    final spacing = themeFiles['spacing.dart'] ?? '';
    await assertInFile(file: themeFile('spacing.dart'), code: spacing, at: <String>['get ^massive^']);

    // Act
    final files = await EditorFix(result).apply(factory: RemoveUnusedThemeValue.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], spacing.replaceFirst('  double get massive => 64;\n\n', ''));
  }

  Future<void> test_fixRemovesAGroupWithItsGetter() async {
    // Arrange
    readInAView('Theme.colors.action.highlight');
    final colors = themeFiles['colors.dart'] ?? '';
    await assertInFile(file: themeFile('colors.dart'), code: colors, at: <String>['FeedbackColors get ^feedback^']);

    // Act
    final files = await EditorFix(result).apply(factory: RemoveUnusedThemeValue.new, provider: resourceProvider);

    // Assert
    final group = colors.substring(colors.indexOf('\nfinal class FeedbackColors'));
    expect(
      files[result.path],
      colors.replaceFirst('\n\n  FeedbackColors get feedback => const FeedbackColors();', '').replaceFirst(group, ''),
    );
  }
}
