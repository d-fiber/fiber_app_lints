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

import 'package:fiber_app_lints/src/rules/theme/theme_value_type.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeValueTypeTest);
  });
}

/// The import of every file of the theme.
const String _import = "import 'package:fiber_app/theme/mobile.dart';\n\n";

/// The file of the theme [name] with [member] added after [after].
String _with({required String name, required String after, required String member}) =>
    (themeFiles[name] ?? '').replaceFirst(after, '$after\n\n  $member');

@reflectiveTest
final class ThemeValueTypeTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemeValueType();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_anIntInTheSpaces() async {
    // Act
    await assertInFile(
      file: themeFile('spacing.dart'),
      code: '${_import}final class Spacing extends BaseSpacing {\n  const Spacing();\n\n  int get small => 4;\n}\n',
      at: <String>['int get ^small^'],
    );

    // Assert
    expect(
      result.diagnostics.single.message,
      "The value 'small' has the type int, but the values of Spacing are double.",
    );
  }

  Future<void> test_aColorInTheRadii() => assertInFile(
    file: themeFile('radii.dart'),
    code: _with(name: 'radii.dart', after: 'double get small => 4;', member: 'Color get card => const Color(0);'),
    at: <String>['Color get ^card^'],
  );

  Future<void> test_aNumberInTheFonts() => assertInFile(
    file: themeFile('fonts.dart'),
    code: _with(name: 'fonts.dart', after: 'const Fonts();', member: 'double get size => 12;'),
    at: <String>['double get ^size^'],
  );

  Future<void> test_anIntInTheDurations() => assertInFile(
    file: themeFile('durations.dart'),
    code: _with(name: 'durations.dart', after: 'const Durations();', member: 'int get delay => 300;'),
    at: <String>['int get ^delay^'],
  );

  Future<void> test_aColorOfColors() => assertInFile(
    file: themeFile('colors.dart'),
    code: _with(name: 'colors.dart', after: 'const Colors();', member: 'Color get brand => const Color(0);'),
    at: <String>['Color get ^brand^'],
  );

  Future<void> test_aNumberInAGroupOfColors() => assertInFile(
    file: themeFile('colors.dart'),
    code: _with(name: 'colors.dart', after: 'const FeedbackColors();', member: 'double get opacity => 0.5;'),
    at: <String>['double get ^opacity^'],
  );

  Future<void> test_theValuesTheAppAddsToTheInteraction() => assertInFile(
    file: themeFile('interaction.dart'),
    code: _with(
      name: 'interaction.dart',
      after: 'const Interaction();',
      member:
          'double get dragThreshold => 8;\n\n  Color get selected => brandAt(0.2);\n\n  String get cursor => "hand";',
    ),
    at: <String>['String get ^cursor^'],
  );

  Future<void> test_aNumberInTheLayout() async {
    // Act
    await assertInFile(
      file: themeFile('layout.dart'),
      code: _with(name: 'layout.dart', after: 'const Layout();', member: 'double get gutter => 16;'),
      at: <String>['double get ^gutter^'],
    );

    // Assert
    expect(
      result.diagnostics.single.message,
      "The value 'gutter' has the type double, but the values of Layout are EdgeInsets.",
    );
  }

  Future<void> test_aNullablePaddingOfTheLayout() => assertInFile(
    file: themeFile('layout.dart'),
    code: _with(name: 'layout.dart', after: 'const Layout();', member: 'EdgeInsets? get card => null;'),
    at: <String>['EdgeInsets? get ^card^'],
  );

  Future<void> test_aDurationInTheTransitions() async {
    // Act
    await assertInFile(
      file: themeFile('transitions.dart'),
      code: _with(
        name: 'transitions.dart',
        after: 'const Transitions();',
        member: 'Duration get page => const Duration(milliseconds: 300);',
      ),
      at: <String>['Duration get ^page^'],
    );

    // Assert
    expect(result.diagnostics.single.message, contains('the values of Transitions are ThemeChangeAnimation'));
  }

  Future<void> test_anAnimationTheAppAddsToTheTransitions() => assertInFile(
    file: themeFile('transitions.dart'),
    code: _with(
      name: 'transitions.dart',
      after: 'const Transitions();',
      member:
          'ThemeChangeAnimation get quick => const ThemeChangeAnimation.fade(duration: Duration(milliseconds: 100));',
    ),
  );

  Future<void> test_aNullableSpace() async {
    // Act
    await assertInFile(
      file: themeFile('spacing.dart'),
      code:
          '${_import}final class Spacing extends BaseSpacing {\n  const Spacing();\n\n  double? get optional => null;\n}\n',
      at: <String>['double? get ^optional^'],
    );

    // Assert
    expect(result.diagnostics.single.message, contains('has the type double?, but the values of Spacing are double'));
  }

  Future<void> test_aNullableColorOfAGroup() => assertInFile(
    file: themeFile('colors.dart'),
    code: _with(name: 'colors.dart', after: '  const FeedbackColors();', member: 'Color? get warning => null;'),
    at: <String>['Color? get ^warning^'],
  );

  Future<void> test_anOverrideOfNothing() async {
    // Arrange
    final file = newFile(
      '$testPackageLibPath/${themeFile('spacing.dart')}',
      '${_import}final class Spacing extends BaseSpacing {\n  const Spacing();\n\n  @override\n  int get gutter => 4;\n}\n',
    );

    // Act
    final unit = await resolveFile(file.path);

    // Assert
    expect(unit.diagnostics.where((diagnostic) => diagnostic.diagnosticCode == ThemeValueType.code), hasLength(1));
  }

  Future<void> test_aBaseThroughATypedef() async {
    // Act
    await assertInFile(
      file: themeFile('spacing.dart'),
      code:
          '${_import}typedef Base = BaseSpacing;\n\nfinal class Spacing extends Base {\n  const Spacing();\n\n'
          '  int get small => 4;\n}\n',
      at: <String>['int get ^small^'],
    );

    // Assert
    expect(result.diagnostics.single.message, contains('the values of Spacing are double'));
  }

  Future<void> test_aGroupThatDoesNotResolve() async {
    // Arrange
    final file = newFile(
      '$testPackageLibPath/${themeFile('colors.dart')}',
      _with(name: 'colors.dart', after: '  const FeedbackColors();', member: 'Missing get missing => 0;'),
    );

    // Act
    final unit = await resolveFile(file.path);

    // Assert
    expect(unit.diagnostics.where((diagnostic) => diagnostic.diagnosticCode == ThemeValueType.code), isEmpty);
  }

  Future<void> test_aShadowThatIsNoList() => assertInFile(
    file: themeFile('shadows.dart'),
    code: _with(
      name: 'shadows.dart',
      after: 'const Shadows();',
      member: 'BoxShadow get flat => const BoxShadow(blurRadius: 1);',
    ),
    at: <String>['BoxShadow get ^flat^'],
  );

  Future<void> test_aNumberInTheEasings() => assertInFile(
    file: themeFile('easings.dart'),
    code: _with(name: 'easings.dart', after: 'const Easings();', member: 'double get linear => 1;'),
    at: <String>['double get ^linear^'],
  );

  Future<void> test_aDurationInTheOpacities() => assertInFile(
    file: themeFile('opacities.dart'),
    code: _with(
      name: 'opacities.dart',
      after: 'const Opacities();',
      member: 'Duration get fade => const Duration(milliseconds: 1);',
    ),
    at: <String>['Duration get ^fade^'],
  );

  Future<void> test_aSizeOfItsOwnInTheSizes() => assertInFile(
    file: themeFile('sizes.dart'),
    code: _with(name: 'sizes.dart', after: 'const Sizes();', member: 'double get content => 720;'),
  );

  Future<void> test_aColorInTheSizes() async {
    // Act
    await assertInFile(
      file: themeFile('sizes.dart'),
      code: _with(name: 'sizes.dart', after: 'const Sizes();', member: 'Color get tint => const Color(0);'),
      at: <String>['Color get ^tint^'],
    );

    // Assert
    expect(
      result.diagnostics.single.message,
      "The value 'tint' has the type Color, but the values of Sizes are double or the groups of sizes of sizes.dart.",
    );
  }

  Future<void> test_anIntInTheSizes() => assertInFile(
    file: themeFile('sizes.dart'),
    code: _with(name: 'sizes.dart', after: 'const Sizes();', member: 'int get content => 720;'),
    at: <String>['int get ^content^'],
  );

  Future<void> test_aColorInAGroupOfSizes() => assertInFile(
    file: themeFile('sizes.dart'),
    code: _with(name: 'sizes.dart', after: 'const ControlSizes();', member: 'Color get tint => const Color(0);'),
    at: <String>['Color get ^tint^'],
  );

  Future<void> test_aNumberInTheButtons() async {
    // Arrange
    writeTheme(except: <String>['buttons.dart']);
    final code = _with(name: 'buttons.dart', after: 'const Buttons();', member: 'double get height => 48;');

    // Act
    await assertInFile(file: themeFile('buttons.dart'), code: code, at: <String>['double get ^height^']);

    // Assert
    expect(result.diagnostics.single.message, contains('ButtonStyle or IconButtonStyle'));
  }

  Future<void> test_aNumberInTheSegmentedControls() async {
    // Arrange
    writeTheme(except: <String>['segmented_controls.dart']);
    final code = _with(
      name: 'segmented_controls.dart',
      after: 'const SegmentedControls();',
      member: 'double get height => 32;',
    );

    // Act
    await assertInFile(file: themeFile('segmented_controls.dart'), code: code, at: <String>['double get ^height^']);

    // Assert
    expect(result.diagnostics.single.message, contains('SegmentedControlStyle'));
  }

  Future<void> test_aStyleOfAnotherControlInTheSwitches() async {
    // Arrange
    writeTheme(except: <String>['switches.dart']);
    final code = _with(
      name: 'switches.dart',
      after: 'const Switches();',
      member: 'RadioStyle get choice => const RadioStyle();',
    );

    // Act
    await assertInFile(file: themeFile('switches.dart'), code: code, at: <String>['RadioStyle get ^choice^']);

    // Assert
    expect(result.diagnostics.single.message, contains('SwitchStyle'));
  }

  Future<void> test_theStylesOfTheControls() async {
    // Arrange
    writeTheme(except: <String>['checkboxes.dart']);

    // Act
    await assertInFile(file: themeFile('checkboxes.dart'), code: themeFiles['checkboxes.dart']!);

    // Assert
    expect(result.diagnostics, isEmpty);
  }
}
