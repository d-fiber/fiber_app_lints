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

import 'package:fiber_app_lints/src/fixes/theme/use_theme_static.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_static_access.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/editor_fix.dart';
import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeStaticAccessTest);
  });
}

/// The file of a view.
const String _view = 'src/features/home/home_view.dart';

/// A view that reads [value], after [imports].
String _viewReading({required String value, required String imports}) =>
    '''
import 'package:flutter/widgets.dart';

$imports
final class HomeView extends StatelessWidget {
  const HomeView();

  Color get tint => $value;
}
''';

@reflectiveTest
final class ThemeStaticAccessTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemeStaticAccess();
    super.setUp();
    writeTheme();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aPartCreatedInAView() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewReading(value: 'const Colors().action.primary', imports: "import '../../common/theme/colors.dart';\n"),
      at: <String>['=> ^const Colors()^.'],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, 'Read it as Theme.colors.');
  }

  Future<void> test_aGroupCreatedInAView() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewReading(value: 'const FeedbackColors().error', imports: "import '../../common/theme/colors.dart';\n"),
      at: <String>['=> ^const FeedbackColors()^.'],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, 'Read it as Theme.colors.feedback.');
  }

  Future<void> test_aPartCreatedInAnotherPart() => assertInFile(
    file: themeFile('radii.dart'),
    code: (themeFiles['radii.dart'] ?? '')
        .replaceFirst('double get medium => 8;', 'double get medium => const Spacing().small;')
        .replaceFirst(
          "import 'package:fiber_app/theme/mobile.dart';",
          "import 'package:fiber_app/theme/mobile.dart';\n\nimport 'spacing.dart';",
        ),
    at: <String>['^const Spacing()^'],
  );

  Future<void> test_theThemeGivenToTheApp() => assertInFile(
    file: 'main.dart',
    code: "import 'src/common/theme/theme.dart';\n\nfinal Object theme = const Theme();\n\nvoid main() {}\n",
  );

  Future<void> test_aGeneratedFile() => assertInFile(
    file: 'gen/widgets/gap.g.dart',
    code: "import '../../src/common/theme/spacing.dart';\n\nfinal double small = const Spacing().small;\n",
  );

  Future<void> test_fixReadsThroughThemeAndImportsIt() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewReading(value: 'const FeedbackColors().error', imports: "import '../../common/theme/colors.dart';\n"),
      at: <String>['=> ^const FeedbackColors()^.'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeStatic.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewReading(
        value: 'Theme.colors.feedback.error',
        imports: "import '../../common/theme/colors.dart';\nimport '../../common/theme/theme.dart';\n",
      ),
    );
  }
}
