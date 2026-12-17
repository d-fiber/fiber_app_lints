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

import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/fixes/theme/complete_theme_parts.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_parts_complete.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/editor_fix.dart';
import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemePartsCompleteTest);
  });
}

/// `theme.dart` as `fiber create` writes it.
/// The `Theme` of [themeFiles] without the parts it holds only when the app
/// has them, which the fix leaves alone.
final String _theme = (themeFiles['theme.dart'] ?? '')
    .replaceFirst("import 'springs.dart';\nimport 'surfaces.dart';\n", '')
    .replaceFirst('  static const Springs springs = Springs();\n  static const Surfaces surfaces = Surfaces();\n', '')
    .replaceFirst('        springs: springs,\n', '');

@reflectiveTest
final class ThemePartsCompleteTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemePartsComplete();
    super.setUp();
    writeTheme(except: <String>['theme.dart']);
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aPartGivenToAnotherParameter() async {
    // Act
    await assertDiagnosticsOf(_theme.replaceFirst('spacing: spacing,', 'spacing: radii,'), <String>[
      '^spacing^: radii',
    ]);

    // Assert
    expect(
      result.diagnostics
          .where((diagnostic) => diagnostic.diagnosticCode.lowerCaseName == 'theme_parts_complete')
          .single
          .message,
      contains('spacing is given radii'),
    );
  }

  Future<void> test_aPartThatIsNotConst() => assertInFile(
    file: themeFile('theme.dart'),
    code: _theme
        .replaceFirst('static const Radii radii', 'static final Radii radii')
        .replaceFirst('const Theme()', 'Theme()'),
    at: <String>['Radii ^radii^ ='],
  );

  Future<void> test_aMissingPart() async {
    // Arrange
    final code = _theme
        .replaceFirst('  static const Durations durations = Durations();\n', '')
        .replaceFirst('        durations: durations,\n', '');

    // Assert
    await assertDiagnosticsOf(code, <String>['class ^Theme^ ', '^super^(']);
  }

  Future<void> test_fixCompletesThePartsAndTheSuperCall() async {
    // Arrange
    await assertDiagnosticsOf(
      _theme
          .replaceFirst('  static const Durations durations = Durations();\n', '')
          .replaceFirst('        durations: durations,\n', '')
          .replaceFirst('spacing: spacing,', 'spacing: radii,'),
      <String>['class ^Theme^ ', '^super^(', '^spacing^: radii'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: CompleteThemeParts.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], _theme);
  }

  Future<void> test_aTypeLeftToInference() =>
      assertDiagnosticsOf(_theme.replaceFirst('static const Fonts fonts', 'static const fonts'), <String>[]);

  Future<void> test_aPartGivenThroughTheme() =>
      assertDiagnosticsOf(_theme.replaceFirst('colors: colors,', 'colors: Theme.colors,'), <String>[]);

  Future<void> test_aPartNotCreatedAsItsClass() => assertDiagnosticsOf(
    _theme.replaceFirst(
      'static const Radii radii = Radii();',
      'static const Radii radii = other;\n  static const Radii other = Radii();',
    ),
    <String>['Radii ^radii^ ='],
  );

  Future<void> test_fixAddsAMissingPartInItsPlace() async {
    // Arrange
    await assertDiagnosticsOf(
      _theme
          .replaceFirst('  static const Colors colors = Colors();\n', '')
          .replaceFirst('        colors: colors,\n', ''),
      <String>['class ^Theme^ ', '^super^('],
    );

    // Act
    final files = await EditorFix(result).apply(factory: CompleteThemeParts.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], _theme);
  }

  Future<void> test_aThemeWithoutTheLayoutAndTheTransitions() async {
    // Arrange
    final code = _theme
        .replaceFirst('  static const Layout layout = Layout();\n', '')
        .replaceFirst('  static const Transitions transitions = Transitions();\n', '')
        .replaceFirst('        layout: layout,\n', '')
        .replaceFirst('        transitions: transitions,\n', '');

    // Act
    await assertDiagnosticsOf(code, <String>['class ^Theme^ ', 'class ^Theme^ ', '^super^(', '^super^(']);

    // Assert
    expect(
      result.diagnostics.map((diagnostic) => diagnostic.message),
      containsAll(<Matcher>[
        contains('no static const Layout layout'),
        contains('no static const Transitions transitions'),
        contains('super(...) misses layout'),
        contains('super(...) misses transitions'),
      ]),
    );
  }

  Future<void> test_fixAddsTheLayoutBeforeTheTransitions() async {
    // Arrange
    await assertDiagnosticsOf(
      _theme
          .replaceFirst('  static const Layout layout = Layout();\n', '')
          .replaceFirst('        layout: layout,\n', ''),
      <String>['class ^Theme^ ', '^super^('],
    );

    // Act
    final files = await EditorFix(result).apply(factory: CompleteThemeParts.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], _theme);
  }

  Future<void> test_fixKeepsTheCommentsAndTheOtherArguments() async {
    // Arrange
    final code = _theme
        .replaceFirst(': super(\n', ': super(\n        // The colors of the brand.\n')
        .replaceFirst('spacing: spacing,', 'spacing: radii,');
    await assertDiagnosticsOf(code, <String>['^spacing^: radii']);

    // Act
    final files = await EditorFix(result).apply(factory: CompleteThemeParts.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], code.replaceFirst('spacing: radii,', 'spacing: spacing,'));
  }

  Future<void> test_fixIsNotOfferedWhenItCannotChangeAnything() async {
    // Arrange
    await assertDiagnosticsOf(
      _theme.replaceFirst(
        'static const Durations durations = Durations();',
        'static const FiberDurations durations = Durations(), otherDurations = Durations();',
      ),
      <String>['FiberDurations ^durations^ ='],
    );

    // Act
    final files = await EditorFix(result).apply(factory: CompleteThemeParts.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixAddsNoStaticWhoseNameAGetterTakes() async {
    // Arrange
    await assertDiagnosticsOf(
      _theme
          .replaceFirst('  static const Colors colors = Colors();\n', '')
          .replaceFirst('colors: colors,', 'colors: const Colors(),')
          .replaceFirst('\n  const Theme()', '\n  Colors get colors => const Colors();\n\n  const Theme()'),
      <String>['class ^Theme^ ', '^colors^: const Colors()'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: CompleteThemeParts.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixAddsTheLastPartAfterTheOthers() async {
    // Arrange
    await assertDiagnosticsOf(
      _theme
          .replaceFirst('  static const Transitions transitions = Transitions();\n', '')
          .replaceFirst('        transitions: transitions,\n', ''),
      <String>['class ^Theme^ ', '^super^('],
    );

    // Act
    final files = await EditorFix(result).apply(factory: CompleteThemeParts.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], _theme);
  }

  Future<void> test_fixAddsTheLastArgumentAfterOneWithoutComma() async {
    // Arrange
    await assertDiagnosticsOf(
      _theme.replaceFirst('        layout: layout,\n        transitions: transitions,\n', '        layout: layout\n'),
      <String>['^super^('],
    );

    // Act
    final files = await EditorFix(result).apply(factory: CompleteThemeParts.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], _theme);
  }

  Future<void> test_fixWritesTheSuperCallOfAConstructorWithoutOne() async {
    // Arrange
    final start = _theme.indexOf('\n    : super(');
    final code = '${_theme.substring(0, start)};\n}\n';
    await assertDiagnosticsOf(code, <String>['const ^Theme^()']);

    // Act
    final files = await EditorFix(result).apply(factory: CompleteThemeParts.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], _theme);
  }

  Future<void> test_fixFillsAnEmptySuperCall() async {
    // Arrange
    final start = _theme.indexOf('(\n        colors: colors,');
    final code = '${_theme.substring(0, start)}();\n}\n';
    await assertDiagnosticsOf(code, List<String>.filled(ThemePart.held.length, '^super^('));

    // Act
    final files = await EditorFix(result).apply(factory: CompleteThemeParts.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], _theme);
  }

  /// Asserts the diagnostics of [code], written in `theme.dart`, on
  /// [at], the compiler's error on the missing parameter left out.
  Future<void> assertDiagnosticsOf(String code, List<String> at) async {
    newFile('$testPackageLibPath/${themeFile('theme.dart')}', code);
    result = await resolveFile('$testPackageLibPath/${themeFile('theme.dart')}');
    final reported = <int>[
      for (final diagnostic in result.diagnostics)
        if (diagnostic.diagnosticCode.lowerCaseName == 'theme_parts_complete') diagnostic.offset,
    ];
    expect(
      reported,
      unorderedEquals(<int>[
        for (final snippet in at) code.indexOf(snippet.replaceAll('^', '')) + snippet.indexOf('^'),
      ]),
    );
  }
}
