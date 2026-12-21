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
    newPackage('shared').addFile('lib/gen/theme/spacing.g.dart', 'final class Spacing {\n  const Spacing();\n}\n');
    super.setUp();
    writeTheme();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aPartCreatedInAView() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewReading(
        value: 'const Colors().action.primary',
        imports: "import '../../../gen/theme/colors.g.dart';\n",
      ),
      at: <String>['=> ^const Colors()^.'],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, 'Read it as Theme.colors.');
  }

  Future<void> test_aGroupCreatedInAView() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewReading(
        value: 'const FeedbackColors().error',
        imports: "import '../../../gen/theme/colors.g.dart';\n",
      ),
      at: <String>['=> ^const FeedbackColors()^.'],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, 'Read it as Theme.colors.feedback.');
  }

  Future<void> test_aPartCreatedInAnotherPartToAvoidACycle() => assertInFile(
    file: themeFile('radii.g.dart'),
    code: (themeFiles['radii.g.dart'] ?? '')
        .replaceFirst('double get medium => 8;', 'double get medium => const Spacing().small;')
        .replaceFirst(
          "import 'package:fiber_app/theme/mobile.dart';",
          "import 'package:fiber_app/theme/mobile.dart';\n\nimport 'spacing.g.dart';",
        ),
  );

  Future<void> test_theThemeGivenToTheApp() => assertInFile(
    file: 'main.dart',
    code: "import 'gen/theme/theme.g.dart';\n\nfinal Object theme = const Theme();\n\nvoid main() {}\n",
  );

  Future<void> test_aGeneratedFile() => assertInFile(
    file: 'gen/widgets/gap.g.dart',
    code: "import '../theme/spacing.g.dart';\n\nfinal double small = const Spacing().small;\n",
  );

  Future<void> test_fixReadsThroughThemeAndImportsIt() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewReading(
        value: 'const FeedbackColors().error',
        imports: "import '../../../gen/theme/colors.g.dart';\n",
      ),
      at: <String>['=> ^const FeedbackColors()^.'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeStatic.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewReading(value: 'Theme.colors.feedback.error', imports: "import '../../../gen/theme/theme.g.dart';\n"),
    );
  }

  Future<void> test_aPartCreatedThroughAnAliasOrTornOff() => assertInFile(
    file: _view,
    code: _viewReading(
      value: 'const C().action.primary',
      imports: "import '../../../gen/theme/colors.g.dart';\n\ntypedef C = Colors;\n\nfinal Object make = Colors.new;\n",
    ),
    at: <String>['= ^Colors.new^;', '=> ^const C()^.'],
  );

  Future<void> test_aPartCreatedInTheGeneratedTheme() => assertInFile(
    file: themeFile('spacing.g.dart'),
    code: '${themeFiles['spacing.g.dart']}\nconst Object spacing = Spacing();\n',
  );

  Future<void> test_aGroupCreatedInColors() => assertInFile(
    file: themeFile('colors.g.dart'),
    code: '${themeFiles['colors.g.dart']}\nconst Object feedback = FeedbackColors();\n',
  );

  Future<void> test_aGroupNoGetterGives() async {
    // Arrange
    newFile(
      '$testPackageLibPath/${themeFile('colors.g.dart')}',
      '${themeFiles['colors.g.dart']}\nfinal class ChartColors {\n  const ChartColors();\n}\n',
    );

    // Act
    await assertInFile(
      file: _view,
      code: _viewReading(
        value: 'const ChartColors().hashCode',
        imports: "import '../../../gen/theme/colors.g.dart';\n",
      ).replaceFirst('Color get tint', 'int get tint'),
      at: <String>['=> ^const ChartColors()^.'],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, contains('once a getter of Colors gives it'));
  }

  Future<void> test_aThemeOfAnotherPackage() => assertInFile(
    file: _view,
    code: _viewReading(
      value: 'Color(const Spacing().hashCode)',
      imports: "import 'package:shared/gen/theme/spacing.g.dart';\n",
    ),
  );

  Future<void> test_fixReadsAPartInAConstant() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewReading(
        value: 'Color(0)',
        imports: "import '../../../gen/theme/colors.g.dart';\n",
      ).replaceFirst('Color get tint', 'List<Object> get all => const <Object>[Colors()];\n\n  Color get tint'),
      at: <String>['^Colors()^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeStatic.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewReading(
        value: 'Color(0)',
        imports: "import '../../../gen/theme/theme.g.dart';\n",
      ).replaceFirst('Color get tint', 'List<Object> get all => const <Object>[Theme.colors];\n\n  Color get tint'),
    );
  }

  Future<void> test_fixIsNotOfferedForAGroupInAConstant() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewReading(
        value: 'Color(0)',
        imports: "import '../../../gen/theme/colors.g.dart';\n",
      ).replaceFirst('Color get tint', 'List<Object> get all => const <Object>[FeedbackColors()];\n\n  Color get tint'),
      at: <String>['^FeedbackColors()^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeStatic.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixReadsThePrefixOfTheTheme() async {
    // Arrange
    final written = newFile(
      '$testPackageLibPath/$_view',
      _viewReading(
        value: 'const Colors().action.primary',
        imports: "import '../../../gen/theme/colors.g.dart';\nimport '../../../gen/theme/theme.g.dart' as th;\n",
      ),
    );
    result = await resolveFile(written.path);

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeStatic.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewReading(
        value: 'th.Theme.colors.action.primary',
        imports: "import '../../../gen/theme/theme.g.dart' as th;\n",
      ),
    );
  }

  Future<void> test_fixKeepsTheImportOfAPartStillRead() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewReading(
        value: 'const Colors().action.primary',
        imports: "import '../../../gen/theme/colors.g.dart';\n",
      ).replaceFirst('Color get tint', 'FeedbackColors? get group => null;\n\n  Color get tint'),
      at: <String>['=> ^const Colors()^.'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeStatic.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewReading(
        value: 'Theme.colors.action.primary',
        imports: "import '../../../gen/theme/colors.g.dart';\nimport '../../../gen/theme/theme.g.dart';\n",
      ).replaceFirst('Color get tint', 'FeedbackColors? get group => null;\n\n  Color get tint'),
    );
  }
}
