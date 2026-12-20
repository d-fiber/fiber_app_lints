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

import 'package:fiber_app_lints/src/rules/theme/stale_generated_widgets.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(StaleGeneratedWidgetsTest);
  });
}

/// A generated widget [widget], with a constructor for each of [names].
String _widget({required String widget, required List<String> names, String reads = ''}) =>
    "import '../../../src/common/theme/theme.dart';\n\n"
    'final class $widget {\n'
    '${names.map((name) => '  const $widget.$name();\n').join()}'
    '}\n$reads';

@reflectiveTest
final class StaleGeneratedWidgetsTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = StaleGeneratedWidgets();
    super.setUp();
    writeTheme(except: const <String>['theme.dart']);
  }

  /// Writes the generated `Gap` and `Text`, with the constructors of
  /// [spaces] and [styles].
  void _generate({required List<String> spaces, required List<String> styles, String reads = ''}) {
    newFile('$testPackageLibPath/gen/widgets/layout/gap.g.dart', _widget(widget: 'Gap', names: spaces, reads: reads));
    newFile('$testPackageLibPath/gen/widgets/text/text.g.dart', _widget(widget: 'Text', names: styles));
  }

  static const List<String> _spaces = <String>['none', 'small', 'medium', 'massive'];

  static const List<String> _styles = <String>['title1', 'body1'];

  Future<void> test_widgetsThatMatchTheTheme() {
    // Arrange
    _generate(spaces: _spaces, styles: _styles, reads: 'double get gap => Theme.spacing.small;\n');

    // Assert
    return assertInFile(file: themeFile('theme.dart'), code: themeFiles['theme.dart'] ?? '');
  }

  Future<void> test_anAppWhoseWidgetsAreNotGenerated() =>
      assertInFile(file: themeFile('theme.dart'), code: themeFiles['theme.dart'] ?? '');

  Future<void> test_aSpaceAddedAfterTheBuild() async {
    // Arrange
    _generate(spaces: _spaces.where((space) => space != 'small').toList(), styles: _styles);

    // Act
    await assertInFile(
      file: themeFile('theme.dart'),
      code: themeFiles['theme.dart'] ?? '',
      at: <String>['final class ^Theme^ extends'],
    );

    // Assert
    expect(result.diagnostics.single.message, contains('Gap has no constructor Gap.small'));
  }

  Future<void> test_aStyleRemovedAfterTheBuild() async {
    // Arrange
    _generate(
      spaces: _spaces,
      styles: <String>[..._styles, 'caption3'],
      reads: 'double get gap => Theme.spacing.huge;\n',
    );

    // Act
    await assertInFile(
      file: themeFile('theme.dart'),
      code: themeFiles['theme.dart'] ?? '',
      at: <String>['final class ^Theme^ extends'],
    );

    // Assert
    expect(
      result.diagnostics.single.message,
      allOf(
        contains('Text.caption3 has no value in the theme'),
        contains('Theme.spacing.huge, read by a generated widget, does not exist'),
      ),
    );
  }

  Future<void> test_aSeparatorAndAnIconThatReadTheTheme() {
    // Arrange
    _generate(spaces: _spaces, styles: _styles);
    newFile(
      '$testPackageLibPath/gen/widgets/layout/separator.g.dart',
      _widget(widget: 'Separator', names: _spaces, reads: 'double get thickness => Theme.borders.thin;\n'),
    );
    newFile(
      '$testPackageLibPath/gen/widgets/icon/icon.g.dart',
      _widget(widget: 'Icon', names: <String>['heart'], reads: 'double get size => Theme.sizes.icon.standard;\n'),
    );

    // Assert
    return assertInFile(file: themeFile('theme.dart'), code: themeFiles['theme.dart'] ?? '');
  }

  Future<void> test_aSeparatorGeneratedBeforeTheBorders() async {
    // Arrange
    _generate(spaces: _spaces, styles: _styles);
    newFile('$testPackageLibPath/gen/widgets/layout/separator.g.dart', _widget(widget: 'Separator', names: _spaces));

    // Act
    await assertInFile(
      file: themeFile('theme.dart'),
      code: themeFiles['theme.dart'] ?? '',
      at: <String>['final class ^Theme^ extends'],
    );

    // Assert
    expect(result.diagnostics.single.message, contains('Separator does not draw its line in Theme.borders.thin'));
  }

  Future<void> test_anIconGeneratedBeforeTheIconSizes() async {
    // Arrange
    _generate(spaces: _spaces, styles: _styles);
    newFile('$testPackageLibPath/gen/widgets/icon/icon.g.dart', _widget(widget: 'Icon', names: <String>['heart']));

    // Act
    await assertInFile(
      file: themeFile('theme.dart'),
      code: themeFiles['theme.dart'] ?? '',
      at: <String>['final class ^Theme^ extends'],
    );

    // Assert
    expect(result.diagnostics.single.message, contains('Icon does not draw at Theme.sizes.icon.standard'));
  }

  /// Writes `surfaces.dart` with the getters [getters].
  void _surfaces(List<String> getters) => newFile(
    '$testPackageLibPath/${themeFile('surfaces.dart')}',
    "import 'package:fiber_app/theme/mobile.dart';\n\n"
        'final class Surfaces extends BaseSurfaces {\n'
        '  const Surfaces();\n\n'
        '${getters.map((getter) => '  SurfaceStyle get $getter => const SurfaceStyle();\n').join()}'
        '}\n',
  );

  /// The `Theme` of [themeFiles] that still holds the surfaces of `surfaces.dart`, as before fiber forge generated
  /// them in `lib/gen/widgets/styles/`.
  static final String _themeWithSurfaces = (themeFiles['theme.dart'] ?? '')
      .replaceFirst("import 'spacing.dart';\n", "import 'spacing.dart';\nimport 'surfaces.dart';\n")
      .replaceFirst(
        '  static const Springs springs = Springs();\n',
        '  static const Springs springs = Springs();\n  static const Surfaces surfaces = Surfaces();\n',
      );

  Future<void> test_aPressableAndABounceableThatTakeTheSurfaces() {
    // Arrange
    _generate(spaces: _spaces, styles: _styles);
    _surfaces(const <String>['pressable', 'bounceable', 'card']);
    newFile(
      '$testPackageLibPath/gen/widgets/interaction/pressable.g.dart',
      _widget(
        widget: 'Pressable',
        names: const <String>['card'],
        reads: 'Object get styles => [Theme.surfaces.pressable, Theme.surfaces.card];\n',
      ),
    );
    newFile(
      '$testPackageLibPath/gen/widgets/interaction/bounceable.g.dart',
      _widget(
        widget: 'Bounceable',
        names: const <String>['card'],
        reads: 'Object get styles => [Theme.surfaces.bounceable, Theme.surfaces.card];\n',
      ),
    );

    // Assert
    return assertInFile(file: themeFile('theme.dart'), code: _themeWithSurfaces);
  }

  Future<void> test_aPressableAndABounceableWithoutSurfaces() {
    // Arrange
    _generate(spaces: _spaces, styles: _styles);
    newFile(
      '$testPackageLibPath/gen/widgets/interaction/pressable.g.dart',
      _widget(widget: 'Pressable', names: const <String>[]),
    );
    newFile(
      '$testPackageLibPath/gen/widgets/interaction/bounceable.g.dart',
      _widget(widget: 'Bounceable', names: const <String>[]),
    );

    // Assert
    return assertInFile(file: themeFile('theme.dart'), code: themeFiles['theme.dart'] ?? '');
  }

  Future<void> test_surfacesGeneratedWithTheirWidgets() {
    // Arrange
    _generate(spaces: _spaces, styles: _styles);
    newFile(
      '$testPackageLibPath/gen/widgets/interaction/pressable.g.dart',
      _widget(widget: 'Pressable', names: const <String>['card']),
    );

    // Assert
    return assertInFile(file: themeFile('theme.dart'), code: themeFiles['theme.dart'] ?? '');
  }

  Future<void> test_aPressableAndABounceableGeneratedBeforeTheirSurfaces() async {
    // Arrange
    _generate(spaces: _spaces, styles: _styles);
    _surfaces(const <String>['pressable', 'card']);
    newFile(
      '$testPackageLibPath/gen/widgets/interaction/pressable.g.dart',
      _widget(widget: 'Pressable', names: const <String>[]),
    );
    newFile(
      '$testPackageLibPath/gen/widgets/interaction/bounceable.g.dart',
      _widget(widget: 'Bounceable', names: const <String>['tile']),
    );

    // Act
    await assertInFile(
      file: themeFile('theme.dart'),
      code: _themeWithSurfaces,
      at: <String>['final class ^Theme^ extends'],
    );

    // Assert
    expect(
      result.diagnostics.single.message,
      allOf(
        contains('Pressable has no constructor Pressable.card'),
        contains('Pressable does not take Theme.surfaces.pressable'),
        contains('Bounceable has no constructor Bounceable.card'),
        contains('and 1 more'),
      ),
    );
  }
}
