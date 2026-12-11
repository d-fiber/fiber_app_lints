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

import 'package:fiber_app_lints/src/fixes/theme/remove_color_group.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_color_groups_linked.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/editor_fix.dart';
import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeColorGroupsLinkedTest);
  });
}

/// A group of colors no getter of `Colors` gives.
const String _chart = '''

final class ChartColors {
  const ChartColors();

  Color get bar => const ThemeColor(light: Color(0xFF1680D1), dark: Color(0xFF1680D1)).color;
}
''';

@reflectiveTest
final class ThemeColorGroupsLinkedTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemeColorGroupsLinked();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aGroupGivenByNoGetter() => assertInFile(
    file: themeFile('colors.dart'),
    code: '${themeFiles['colors.dart']}$_chart',
    at: <String>['class ^ChartColors^'],
  );

  Future<void> test_aGroupGivenByAGetter() => assertInFile(
    file: themeFile('colors.dart'),
    code:
        (themeFiles['colors.dart'] ?? '').replaceFirst(
          'FeedbackColors get feedback => const FeedbackColors();',
          'FeedbackColors get feedback => const FeedbackColors();\n\n  ChartColors get chart => const ChartColors();',
        ) +
        _chart,
  );

  Future<void> test_aSizeOfItsOwnNextToTheGroups() => assertInFile(
    file: themeFile('sizes.dart'),
    code: (themeFiles['sizes.dart'] ?? '').replaceFirst(
      'ControlSizes get control => const ControlSizes();',
      'ControlSizes get control => const ControlSizes();\n\n  double get content => 720;',
    ),
  );

  Future<void> test_fixRemovesTheGroup() async {
    // Arrange
    final colors = themeFiles['colors.dart'] ?? '';
    await assertInFile(file: themeFile('colors.dart'), code: '$colors$_chart', at: <String>['class ^ChartColors^']);

    // Act
    final files = await EditorFix(result).apply(factory: RemoveColorGroup.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], colors);
  }

  Future<void> test_aGroupGivenUnderTheTypeOfFiber() async {
    // Arrange
    final colors = (themeFiles['colors.dart'] ?? '').replaceFirst(
      'ActionColors get action => const ActionColors();',
      'FiberActionColors get action => const ActionColors();',
    );

    // Act
    await assertInFile(file: themeFile('colors.dart'), code: colors, at: <String>['class ^ActionColors^ extends']);

    // Assert
    expect(
      result.diagnostics.single.message,
      contains("given by 'action' as FiberActionColors, so its own colors are out of reach"),
    );
  }

  Future<void> test_fixKeepsAGroupAnotherGroupExtends() async {
    // Arrange
    final colors = (themeFiles['colors.dart'] ?? '').replaceFirst(
      'FeedbackColors get feedback => const FeedbackColors();',
      'FeedbackColors get feedback => const FeedbackColors();\n\n  DarkChartColors get chart => const DarkChartColors();',
    );
    const dark = '\nbase class DarkChartColors extends ChartColors {\n  const DarkChartColors();\n}\n';
    final chart = _chart.replaceFirst('final class ChartColors', 'base class ChartColors');
    await assertInFile(
      file: themeFile('colors.dart'),
      code: '$colors$chart$dark',
      at: <String>['class ^ChartColors^ {'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: RemoveColorGroup.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixKeepsAGroupAGetterCreates() async {
    // Arrange
    final colors = (themeFiles['colors.dart'] ?? '').replaceFirst(
      'ActionColors get action => const ActionColors();',
      'FiberActionColors get action => const ActionColors();',
    );
    await assertInFile(file: themeFile('colors.dart'), code: colors, at: <String>['class ^ActionColors^ extends']);

    // Act
    final files = await EditorFix(result).apply(factory: RemoveColorGroup.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixKeepsAGroupAViewNames() async {
    // Arrange
    newFile(
      '$testPackageLibPath/src/features/chart/chart_view.dart',
      "import '../../common/theme/colors.dart';\n\nChartColors? chart;\n",
    );
    await assertInFile(
      file: themeFile('colors.dart'),
      code: '${themeFiles['colors.dart']}$_chart',
      at: <String>['class ^ChartColors^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: RemoveColorGroup.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }
}
