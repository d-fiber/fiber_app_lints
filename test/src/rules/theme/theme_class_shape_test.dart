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
}
