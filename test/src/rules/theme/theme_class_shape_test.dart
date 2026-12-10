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

import 'package:fiber_app_lints/src/fixes/theme/add_theme_keyword.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_class_shape.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/editor_fix.dart';
import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeClassShapeTest);
  });
}

/// `radii.dart` with [members] in `Radii`, declared as [header].
String _radii(String members, {String header = 'final class Radii extends FiberRadii'}) =>
    "import 'package:fiber_app/theme/mobile.dart';\n\n$header {\n$members}\n";

/// `transitions.dart` whose change of mode is drawn by the static function
/// [builder].
String _transitions({required String builder}) =>
    """
import 'package:fiber_app/theme/mobile.dart';

final class Transitions extends FiberTransitions {
  const Transitions();

  @override
  ThemeChangeAnimation get themeChange =>
      const ThemeChangeAnimation.custom(builder: $builder, duration: Duration(milliseconds: 300));

  static Widget $builder(ThemeChangeFrame frame) => frame.previousScreen;
}
""";

@reflectiveTest
final class ThemeClassShapeTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemeClassShape();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aClassThatIsNotFinal() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radii('  const Radii();\n', header: 'base class Radii extends FiberRadii'),
    at: <String>['class ^Radii^'],
  );

  Future<void> test_aConstructorThatIsNotConst() =>
      assertInFile(file: themeFile('radii.dart'), code: _radii('  Radii();\n'), at: <String>['  ^Radii^();']);

  Future<void> test_aNamedConstructor() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radii('  const Radii.round();\n'),
    at: <String>['const ^Radii.round^()'],
  );

  Future<void> test_aConstructorWithParameters() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radii('  const Radii({this.scale = 1});\n\n  final double scale;\n'),
    at: <String>['const ^Radii^({'],
  );

  Future<void> test_twoConstructors() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radii('  const Radii();\n\n  const Radii.round();\n'),
    at: <String>['const ^Radii.round^()'],
  );

  Future<void> test_noConstructor() =>
      assertInFile(file: themeFile('radii.dart'), code: _radii(''), at: <String>['class ^Radii^ ']);

  Future<void> test_aMethodASetterAndAStaticMember() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radii(
      '  const Radii();\n\n'
      '  static const double base = 4;\n\n'
      '  double twice(double value) => value * 2;\n\n'
      '  set small(double value) {}\n',
    ),
    at: <String>['double ^base^ =', 'double ^twice^(', 'set ^small^('],
  );

  Future<void> test_aThemeThatOverridesTheChangeOfMode() {
    // Arrange
    writeTheme(except: <String>['theme.dart']);
    final theme = (themeFiles['theme.dart'] ?? '').replaceFirst(
      '      );\n}\n',
      '      );\n\n  ThemeChangeAnimation get themeChangeAnimation => const ThemeChangeAnimation.circle(duration: Duration.zero);\n}\n',
    );

    // Assert
    return assertInFile(file: themeFile('theme.dart'), code: theme, at: <String>['get ^themeChangeAnimation^ =>']);
  }

  Future<void> test_theBuilderOfACustomChangeInTheTransitions() => assertInFile(
    file: themeFile('transitions.dart'),
    code: _transitions(builder: '_wipe'),
  );

  Future<void> test_aPublicStaticMethodInTheTransitions() => assertInFile(
    file: themeFile('transitions.dart'),
    code: _transitions(builder: 'wipe'),
    at: <String>['Widget ^wipe^('],
  );

  Future<void> test_fixAddsFinal() async {
    // Arrange
    final colors = themeFiles['colors.dart'] ?? '';
    await assertInFile(
      file: themeFile('colors.dart'),
      code: colors.replaceFirst('final class FeedbackColors', 'class FeedbackColors'),
      at: <String>['class ^FeedbackColors^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: AddThemeKeyword.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], colors);
  }

  Future<void> test_fixAddsConst() async {
    // Arrange
    await assertInFile(file: themeFile('radii.dart'), code: _radii('  Radii();\n'), at: <String>['  ^Radii^();']);

    // Act
    final files = await EditorFix(result).apply(factory: AddThemeKeyword.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], _radii('  const Radii();\n'));
  }

  Future<void> test_aMixin() {
    // Arrange
    newFile(
      '$testPackageLibPath/src/common/radii_extra.dart',
      "import 'package:fiber_app/theme/mobile.dart';\n\nbase mixin RadiiExtra on FiberRadii {}\n",
    );

    // Assert
    return assertInFile(
      file: themeFile('radii.dart'),
      code: _radii(
        '  const Radii();\n',
        header: "import '../radii_extra.dart';\n\nfinal class Radii extends FiberRadii with RadiiExtra",
      ),
      at: <String>['with RadiiExtra'],
    );
  }

  Future<void> test_anInterface() {
    // Arrange
    newFile('$testPackageLibPath/src/common/rounded.dart', 'abstract interface class Rounded {}\n');

    // Assert
    return assertInFile(
      file: themeFile('radii.dart'),
      code: _radii(
        '  const Radii();\n',
        header: "import '../rounded.dart';\n\nfinal class Radii extends FiberRadii implements Rounded",
      ),
      at: <String>['implements Rounded'],
    );
  }

  Future<void> test_aThemeWithAValueOfItsOwn() {
    // Arrange
    writeTheme(except: <String>['theme.dart']);
    final theme = (themeFiles['theme.dart'] ?? '').replaceFirst(
      '  const Theme()',
      '  static const double gutter = 8;\n\n  int get flags => 3;\n\n  const Theme()',
    );

    // Assert
    return assertInFile(
      file: themeFile('theme.dart'),
      code: theme,
      at: <String>['double ^gutter^ =', 'get ^flags^ =>'],
    );
  }

  Future<void> test_fixAddsNoConstNextToAField() => _assertNoFix(_radii('  Radii();\n\n  double small = 4;\n'));

  Future<void> test_fixAddsNoConstToABody() => _assertNoFix(_radii('  Radii() {}\n'));

  Future<void> test_fixAddsNoConstToANamedConstructor() => _assertNoFix(_radii('  Radii.round();\n'));

  Future<void> test_fixAddsNoConstToASecondConstructor() =>
      _assertNoFix(_radii('  const Radii();\n\n  Radii.round();\n'));

  Future<void> test_fixAddsNoConstWithAPartNotConstant() async {
    // Arrange
    writeTheme(except: <String>['theme.dart']);
    final theme = (themeFiles['theme.dart'] ?? '')
        .replaceFirst('  const Theme()', '  Theme()')
        .replaceFirst('        spacing: spacing,', '        spacing: Spacing(),');
    await assertInFile(file: themeFile('theme.dart'), code: theme, at: <String>['  ^Theme^()']);

    // Act
    final files = await EditorFix(result).apply(factory: AddThemeKeyword.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixAddsConstAfterExternal() async {
    // Arrange
    await assertInFile(
      file: themeFile('radii.dart'),
      code: _radii('  external Radii();\n'),
      at: <String>['external ^Radii^();'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: AddThemeKeyword.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], _radii('  external const Radii();\n'));
  }

  Future<void> test_fixAddsConstToAPrimaryConstructor() async {
    // Arrange
    const code = "import 'package:fiber_app/theme/mobile.dart';\n\nfinal class Radii() extends FiberRadii;\n";
    await assertInFile(file: themeFile('radii.dart'), code: code, at: <String>['class ^Radii()^ extends']);

    // Act
    final files = await EditorFix(result).apply(factory: AddThemeKeyword.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], code.replaceFirst('class Radii()', 'class const Radii()'));
  }

  Future<void> _assertNoFix(String code) async {
    // Arrange
    final written = newFile('$testPackageLibPath/${themeFile('radii.dart')}', code);
    result = await resolveFile(written.path);

    // Act
    final files = await EditorFix(result).apply(factory: AddThemeKeyword.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }
}
