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

import 'package:fiber_app_lints/src/fixes/theme/use_theme_value.dart';
import 'package:fiber_app_lints/src/rules/theme/no_hardcoded_theme_value.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/editor_fix.dart';
import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoHardcodedThemeValueTest);
  });
}

/// The file of a view.
const String _view = 'src/features/home/home_view.dart';

/// A view whose getter `look` gives [value], after [imports].
String _viewGiving(String value, {String imports = ''}) =>
    '''
import 'package:flutter/material.dart';
$imports
final class HomeView extends StatelessWidget {
  const HomeView();

  Object get look => $value;
}
''';

@reflectiveTest
final class NoHardcodedThemeValueTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = NoHardcodedThemeValue();
    super.setUp();
    writeTheme();
  }

  Future<void> test_aColor() => assertInFile(
    file: _view,
    code: _viewGiving('const Color(0xFFE34F45)'),
    at: <String>['^const Color(0xFFE34F45)^'],
  );

  Future<void> test_aColorOfFlutter() =>
      assertInFile(file: _view, code: _viewGiving('Colors.red'), at: <String>['^Colors.red^']);

  Future<void> test_aTextStyle() => assertInFile(
    file: _view,
    code: _viewGiving('const TextStyle(fontSize: 13)'),
    at: <String>['^const TextStyle(fontSize: 13)^'],
  );

  Future<void> test_aThemeFont() => assertInFile(
    file: _view,
    code: _viewGiving(
      'const ThemeFont.all(Font(size: 13)).style',
      imports: "import 'package:fiber_app/theme/mobile.dart' hide TextStyle, Color, FontWeight;\n",
    ),
    at: <String>['^const ThemeFont.all(Font(size: 13))^'],
  );

  Future<void> test_aDuration() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving('const Duration(milliseconds: 300)'),
      at: <String>['^const Duration(milliseconds: 300)^'],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, 'Use Theme.durations.normal.');
  }

  Future<void> test_aRadius() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving('BorderRadius.circular(8)'),
      at: <String>['^BorderRadius.circular(8)^'],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, 'Use Theme.radii.medium.');
  }

  Future<void> test_aSpace() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving('const SizedBox(width: 16)'),
      at: <String>['^const SizedBox(width: 16)^'],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, 'Use Gap.medium(axis: Axis.horizontal).');
  }

  Future<void> test_aSizedBoxThatSizesAWidget() => assertInFile(
    file: _view,
    code: _viewGiving('<Object>[const SizedBox(height: 16, child: Text("")), const SizedBox(width: 4, height: 4)]'),
  );

  Future<void> test_aDurationOfAProvider() => assertInFile(
    file: 'src/features/home/home_provider.dart',
    code: 'const Duration timeout = Duration(seconds: 30);\n',
  );

  Future<void> test_aWidgetOfAScreen() => assertInFile(
    file: 'src/features/home/widgets/home_card.dart',
    code: "import 'package:flutter/material.dart';\n\nconst Object gap = SizedBox(height: 12);\n",
    at: <String>['^SizedBox(height: 12)^'],
  );

  Future<void> test_fixWritesAGap() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving('const SizedBox(height: 16)'),
      at: <String>['^const SizedBox(height: 16)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving('const Gap.medium()', imports: "\nimport '../../../gen/widgets/widgets.g.dart';\n"),
    );
  }

  Future<void> test_fixWritesARadiusOfTheTheme() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving('const BorderRadius.circular(8)'),
      at: <String>['^const BorderRadius.circular(8)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving('BorderRadius.circular(Theme.radii.medium)', imports: "\nimport '../../common/theme/theme.dart';\n"),
    );
  }

  Future<void> test_fixWritesADurationOfTheTheme() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving('const Duration(milliseconds: 300)'),
      at: <String>['^const Duration(milliseconds: 300)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving('Theme.durations.normal', imports: "\nimport '../../common/theme/theme.dart';\n"),
    );
  }

  Future<void> test_fixIsNotOfferedForANumberOfNoValue() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving('BorderRadius.circular(5)'),
      at: <String>['^BorderRadius.circular(5)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }
}
