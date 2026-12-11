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

import 'package:fiber_app_lints/src/fixes/theme/sort_theme_scale.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_scale_order.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/editor_fix.dart';
import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeScaleOrderTest);
  });
}

/// `spacing.dart` with [members] in `Spacing`.
String _spacing(String members) =>
    "import 'package:fiber_app/theme/mobile.dart';\n\n"
    'final class Spacing extends FiberSpacing {\n  const Spacing();\n$members}\n';

@reflectiveTest
final class ThemeScaleOrderTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemeScaleOrder();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aStepSmallerThanTheOneBefore() async {
    // Act
    await assertInFile(
      file: themeFile('spacing.dart'),
      code: _spacing('\n  double get small => 12;\n\n  double get tiny => 4;\n'),
      at: <String>['get ^tiny^'],
    );

    // Assert
    expect(result.diagnostics.single.message, contains("'tiny' of the scale is smaller than 'small'"));
  }

  Future<void> test_aDurationSmallerThanTheOneBefore() => assertInFile(
    file: themeFile('durations.dart'),
    code: (themeFiles['durations.dart'] ?? '').replaceFirst('milliseconds: 250', 'milliseconds: 400'),
    at: <String>['get ^normal^'],
  );

  Future<void> test_aValueNamedAfterItsUse() => assertInFile(
    file: themeFile('spacing.dart'),
    code: _spacing('\n  double get massive => 64;\n\n  double get cardPadding => 10;\n\n  double get huge => 80;\n'),
  );

  Future<void> test_aDerivedValue() => assertInFile(
    file: themeFile('spacing.dart'),
    code: _spacing('\n  double get large => 24;\n\n  double get small => large / 2;\n'),
  );

  Future<void> test_aValueFiberAsksFor() =>
      assertInFile(file: themeFile('durations.dart'), code: themeFiles['durations.dart'] ?? '');

  Future<void> test_fixSortsTheStepsWithTheirComments() async {
    // Arrange
    await assertInFile(
      file: themeFile('spacing.dart'),
      code: _spacing(
        '\n  double get large => 24;\n\n  double get padding => 10;\n\n'
        '  /// The smallest space.\n  double get tiny => 4;\n\n  double get medium => 16;\n',
      ),
      at: <String>['get ^tiny^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: SortThemeScale.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _spacing(
        '\n  /// The smallest space.\n  double get tiny => 4;\n\n  double get padding => 10;\n\n'
        '  double get medium => 16;\n\n  double get large => 24;\n',
      ),
    );
  }

  Future<void> test_aReversedScaleIsReportedOnce() => assertInFile(
    file: themeFile('spacing.dart'),
    code: _spacing('\n  double get large => 24;\n\n  double get medium => 16;\n\n  double get small => 12;\n'),
    at: <String>['get ^medium^'],
  );

  Future<void> test_durationsWrittenAsShorthands() => assertInFile(
    file: themeFile('durations.dart'),
    code: (themeFiles['durations.dart'] ?? '')
        .replaceFirst('const Duration(milliseconds: 250)', 'const .new(milliseconds: 600)')
        .replaceFirst('Duration get fast', 'Duration get instant => .zero;\n\n  Duration get fast'),
    at: <String>['get ^normal^'],
  );

  Future<void> test_aStepWrittenAsASum() => assertInFile(
    file: themeFile('spacing.dart'),
    code: _spacing('\n  double get large => 20 + 4;\n\n  double get medium => 16;\n'),
    at: <String>['get ^medium^'],
  );

  Future<void> test_fixKeepsTheCommentAtTheEndOfALine() => _assertSorted(
    from: '\n  double get small => 12; // twelve\n  double get tiny => 4; // four\n  double get medium => 16;\n',
    to: '\n  double get tiny => 4; // four\n  double get small => 12; // twelve\n  double get medium => 16;\n',
  );

  Future<void> test_fixKeepsABlockComment() => _assertSorted(
    from: '\n  double get large => 24; /* big */\n  /* tiny */ double get tiny => 4;\n',
    to: '\n  /* tiny */ double get tiny => 4;\n  double get large => 24; /* big */\n',
  );

  Future<void> test_fixMovesATodoAboveADocComment() => _assertSorted(
    from: '\n  double get small => 12;\n\n  // TODO(team): check.\n  /// The tiny one.\n  double get tiny => 4;\n',
    to: '\n  // TODO(team): check.\n  /// The tiny one.\n  double get tiny => 4;\n\n  double get small => 12;\n',
  );

  Future<void> test_fixLeavesASectionCommentInItsPlace() => _assertSorted(
    from: '\n  // The scale.\n\n  double get large => 24;\n\n  double get tiny => 4;\n',
    to: '\n  // The scale.\n\n  double get tiny => 4;\n\n  double get large => 24;\n',
  );

  Future<void> _assertSorted({required String from, required String to}) async {
    // Arrange
    final written = newFile('$testPackageLibPath/${themeFile('spacing.dart')}', _spacing(from));
    result = await resolveFile(written.path);

    // Act
    final files = await EditorFix(result).apply(factory: SortThemeScale.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], _spacing(to));
  }

  Future<void> test_aBorderThinnerThanTheOneBefore() async {
    // Act
    await assertInFile(
      file: themeFile('borders.dart'),
      code: (themeFiles['borders.dart'] ?? '').replaceFirst('double get thick => 2;', 'double get thick => 0.5;'),
      at: <String>['get ^thick^'],
    );

    // Assert
    expect(result.diagnostics.single.message, contains("'thick' of the scale is smaller than 'thin'"));
  }

  Future<void> test_aGroupOfSizesSmallerThanTheStepBefore() => assertInFile(
    file: themeFile('sizes.dart'),
    code: (themeFiles['sizes.dart'] ?? '').replaceFirst('double get large => 32;', 'double get large => 20;'),
    at: <String>['get ^large^'],
  );

  Future<void> test_theSizesOfItsOwnAreNoScale() => assertInFile(
    file: themeFile('sizes.dart'),
    code: (themeFiles['sizes.dart'] ?? '').replaceFirst(
      'ControlSizes get control => const ControlSizes();',
      'ControlSizes get control => const ControlSizes();\n\n  double get max => 720;\n\n  double get small => 4;',
    ),
  );
}
