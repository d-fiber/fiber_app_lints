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

import 'package:fiber_app_lints/src/rules/theme/theme_file_classes.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeFileClassesTest);
  });
}

/// The import of every file of the theme.
const String _import = "import 'package:fiber_app/theme/mobile.dart';\n\n";

/// The class of `spacing.dart`.
const String _spacing = 'final class Spacing extends BaseSpacing {\n  const Spacing();\n}\n';

@reflectiveTest
final class ThemeFileClassesTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemeFileClasses();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_anEnum() => assertInFile(
    file: themeFile('spacing.dart'),
    code: '$_import${_spacing}enum Gutter { small }\n',
    at: <String>['enum ^Gutter^'],
  );

  Future<void> test_aFunctionAndAVariable() => assertInFile(
    file: themeFile('spacing.dart'),
    code: '$_import${_spacing}double half(double value) => value / 2;\n\nconst double gutter = 8;\n',
    at: <String>['double ^half^(', 'const double ^gutter^'],
  );

  Future<void> test_anExtension() => assertInFile(
    file: themeFile('spacing.dart'),
    code: '$_import${_spacing}extension Twice on Spacing {\n  double get two => 2;\n}\n',
    at: <String>['extension ^Twice^'],
  );

  Future<void> test_aSecondClass() => assertInFile(
    file: themeFile('spacing.dart'),
    code: '${_import}final class Corner {\n  const Corner();\n}\n\n$_spacing',
    at: <String>['final class ^Corner^'],
  );

  Future<void> test_theClassOfAnotherPart() => assertInFile(
    file: themeFile('spacing.dart'),
    code: '${_import}final class Radii extends BaseRadii {\n  const Radii();\n}\n',
    at: <String>['final class ^Radii^'],
  );

  Future<void> test_theSpacesInTheLayout() =>
      assertInFile(file: themeFile('layout.dart'), code: '$_import$_spacing', at: <String>['final class ^Spacing^']);

  Future<void> test_aFunctionNextToTheTransitions() => assertInFile(
    file: themeFile('transitions.dart'),
    code:
        '${themeFiles['transitions.dart']}\n'
        'Widget wipe(ThemeChangeFrame frame) => frame.previousScreen;\n',
    at: <String>['Widget ^wipe^('],
  );

  Future<void> test_anEmptyFile() => assertInFile(file: themeFile('spacing.dart'), code: '', at: <String>['^^']);

  Future<void> test_theGroupsOfColors() =>
      assertInFile(file: themeFile('colors.dart'), code: themeFiles['colors.dart'] ?? '');

  Future<void> test_aFileOutsideTheTheme() =>
      assertInFile(file: 'src/common/extensions/gutter.dart', code: 'enum Gutter { small }\n');

  Future<void> test_theMessageNamesTheDeclaration() async {
    // Act
    await assertInFile(
      file: themeFile('spacing.dart'),
      code: '$_import${_spacing}enum Gutter { small }\n',
      at: <String>['enum ^Gutter^'],
    );

    // Assert
    expect(result.diagnostics.single.message, contains("spacing.dart of the theme holds 'Gutter'"));
  }

  Future<void> test_aFileWithoutItsClassSaysWhatItMisses() async {
    // Act
    await assertInFile(file: themeFile('spacing.dart'), code: 'library;\n', at: <String>['library;']);

    // Assert
    expect(result.diagnostics.single.message, contains('misses its class: final class Spacing'));
  }

  Future<void> test_aFileOfCommentsOnlyIsReportedOnItsComment() =>
      assertInFile(file: themeFile('radii.dart'), code: '// nothing here\n', at: <String>['^// nothing here^']);

  Future<void> test_aPartDirective() async {
    // Arrange
    newFile(
      '$testPackageLibPath/${themeFile('spacing_part.dart')}',
      "part of 'spacing.dart';\n\nenum Gutter { small }\n",
    );

    // Assert
    await assertInFile(
      file: themeFile('spacing.dart'),
      code: "$_import\npart 'spacing_part.dart';\n\n$_spacing",
      at: <String>["part 'spacing_part.dart';"],
    );
  }

  Future<void> test_anExportDirective() {
    writeTheme(except: <String>['spacing.dart']);
    return assertInFile(
      file: themeFile('spacing.dart'),
      code: "$_import\nexport 'radii.dart';\n\n$_spacing",
      at: <String>["export 'radii.dart';"],
    );
  }

  Future<void> test_anotherFileOfTheFolder() async {
    // Arrange
    const code = 'enum Brand { red, blue }\n';

    // Act
    await assertInFile(file: themeFile('brand.dart'), code: code, at: <String>['^enum^']);

    // Assert
    expect(result.diagnostics.single.message, contains('brand.dart of the theme is not one of the fourteen files'));
  }

  Future<void> test_buttonsLeftInTheTheme() async {
    // Arrange
    writeTheme();
    final code = (styleFiles['buttons.g.dart'] ?? '').replaceAll('../../../src/common/theme/', '');

    // Act
    await assertInFile(file: themeFile('buttons.dart'), code: code, at: <String>['^import^']);

    // Assert
    expect(
      result.diagnostics.single.message,
      contains(
        'buttons.dart of the theme holds styles of the widgets, which fiber forge generates in '
        'lib/gen/widgets/styles/buttons.g.dart',
      ),
    );
  }

  Future<void> test_segmentedControlsLeftInTheTheme() async {
    // Arrange
    writeTheme();
    final code = styleFiles['segmented_controls.g.dart'] ?? '';

    // Act
    await assertInFile(file: themeFile('segmented_controls.dart'), code: code, at: <String>['^import^']);

    // Assert
    expect(result.diagnostics.single.message, contains('lib/gen/widgets/styles/segmented_controls.g.dart'));
  }

  Future<void> test_aSecondClassInAGeneratedStyle() async {
    // Arrange
    writeTheme();
    final code = '${styleFiles['buttons.g.dart']}\nfinal class Corner {\n  const Corner();\n}\n';

    // Act
    await assertInFile(file: styleFile('buttons.g.dart'), code: code);

    // Assert
    expect(result.diagnostics, isEmpty);
  }

  Future<void> test_aFileOfAFolderInsideTheTheme() =>
      assertInFile(file: themeFile('sub/spacing.dart'), code: '$_import$_spacing', at: <String>['^import^']);

  Future<void> test_thePartFileOfAThemeFile() =>
      assertInFile(file: themeFile('spacing_part.dart'), code: "part of 'spacing.dart';\n", at: <String>['^part^']);
}
