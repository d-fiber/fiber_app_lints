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

void main() => defineReflectiveSuite(() => defineReflectiveTests(NoHardcodedThemeValueTest));

/// The file of a view.
const String _view = 'src/features/home/home_view.dart';

/// A view whose getter `look` gives [value], after [imports], with an
/// animation that takes a `duration:` and a `curve:`.
String _viewGiving({required String value, String imports = ''}) =>
    '''
import 'package:material_ui/material_ui.dart';
$imports
final class HomeView extends StatelessWidget {
  const HomeView();

  Object get look => $value;

  Object animate({Duration? duration, Duration? reverseDuration, Curve? curve}) => 0;
}
''';

/// A view that fades [color] by [alpha], written as given.
String _viewFading({required String alpha, String imports = ''}) =>
    '''
import 'package:material_ui/material_ui.dart';
$imports
final class HomeView extends StatelessWidget {
  const HomeView();

  Color fade(Color color) => color.withValues(alpha: $alpha);
}
''';

/// The generated `Icon`, with a `heart` that takes a `size:`.
const String _icon =
    "import 'package:flutter/widgets.dart';\n\n"
    'final class Icon extends Widget {\n'
    '  const Icon.heart({double? size});\n'
    '}\n';

/// The generated `Gap`, with a constructor for each of [names].
String _gap(List<String> names) =>
    "import 'package:flutter/widgets.dart';\n\n"
    'final class Gap extends Widget {\n'
    '${names.map((name) => '  const Gap.$name({super.key, Axis axis = Axis.vertical});\n').join()}'
    '}\n';

@reflectiveTest
final class NoHardcodedThemeValueTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = NoHardcodedThemeValue();
    super.setUp();
    writeTheme();
  }

  /// Writes the generated widgets, with a `Gap` for each of [names].
  void _generate(List<String> names) {
    newFile('$testPackageLibPath/gen/widgets/layout/gap.g.dart', _gap(names));
    newFile('$testPackageLibPath/gen/widgets/widgets.g.dart', "export 'layout/gap.g.dart';\n");
  }

  Future<void> test_aColor() => assertInFile(
    file: _view,
    code: _viewGiving(value: 'const Color(0xFFE34F45)'),
    at: <String>['^const Color(0xFFE34F45)^'],
  );

  Future<void> test_aColorOfFlutter() => assertInFile(
    file: _view,
    code: _viewGiving(value: 'Colors.red'),
    at: <String>['^Colors.red^'],
  );

  Future<void> test_aTextStyle() => assertInFile(
    file: _view,
    code: _viewGiving(value: 'const TextStyle(fontSize: 13)'),
    at: <String>['^const TextStyle(fontSize: 13)^'],
  );

  Future<void> test_aColorInsideATextStyleIsReportedOnce() => assertInFile(
    file: _view,
    code: _viewGiving(value: 'TextStyle(color: Colors.red, fontSize: 13)'),
    at: <String>['^TextStyle(color: Colors.red, fontSize: 13)^'],
  );

  Future<void> test_aFont() => assertInFile(
    file: _view,
    code: _viewGiving(
      value: 'const Font(size: 13, weight: FontWeight.w400, height: null, letterSpacing: 0).style',
      imports: "import 'package:fiber_app/mobile.dart' hide TextStyle, Color, FontWeight;\n",
    ),
    at: <String>['^const Font(size: 13, weight: FontWeight.w400, height: null, letterSpacing: 0)^'],
  );

  Future<void> test_aFontOfEachPlatformIsReportedOncePerFont() => assertInFile(
    file: _view,
    code: _viewGiving(
      value:
          'const MobileValue<Font>(android: Font(size: 13, weight: FontWeight.w400, height: null, letterSpacing: 0), '
          'ios: Font(size: 14, weight: FontWeight.w400, height: null, letterSpacing: 0)).current.style',
      imports: "import 'package:fiber_app/mobile.dart' hide TextStyle, Color, FontWeight;\n",
    ),
    at: <String>[
      '^Font(size: 13, weight: FontWeight.w400, height: null, letterSpacing: 0)^',
      '^Font(size: 14, weight: FontWeight.w400, height: null, letterSpacing: 0)^',
    ],
  );

  Future<void> test_aDuration() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'animate(duration: const Duration(milliseconds: 300))'),
      at: <String>['^const Duration(milliseconds: 300)^'],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, 'Use Theme.durations.normal.');
  }

  Future<void> test_aReverseDurationOfNoValue() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'animate(reverseDuration: const Duration(milliseconds: 120))'),
      at: <String>['^const Duration(milliseconds: 120)^'],
    );

    // Assert
    expect(
      result.diagnostics.single.correctionMessage,
      'No value of Theme.durations gives 120.0 ms: add one to the theme, or use the nearest.',
    );
  }

  Future<void> test_aWaitIsNotALook() => assertInFile(
    file: _view,
    code: _viewGiving(
      value: '<Object>[Future<void>.delayed(const Duration(seconds: 1)), const Duration(milliseconds: 300)]',
    ),
  );

  Future<void> test_aRadius() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'BorderRadius.circular(8)'),
      at: <String>['^BorderRadius.circular(8)^'],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, 'Use BorderRadius.circular(Theme.radii.medium).');
  }

  Future<void> test_aRadiusOfEveryCorner() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'const BorderRadius.all(Radius.circular(8))'),
      at: <String>['^const BorderRadius.all(Radius.circular(8))^'],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, 'Use BorderRadius.all(Radius.circular(Theme.radii.medium)).');
  }

  Future<void> test_aPadding() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving(
        value:
            '<Object>[const EdgeInsets.all(64), EdgeInsets.only(left: 0, top: 12), '
            'const EdgeInsetsDirectional.only(start: 7), EdgeInsets.zero, EdgeInsets.all(0)]',
      ),
      at: <String>[
        '^const EdgeInsets.all(64)^',
        '^EdgeInsets.only(left: 0, top: 12)^',
        '^const EdgeInsetsDirectional.only(start: 7)^',
      ],
    );

    // Assert
    expect(result.diagnostics.map((diagnostic) => diagnostic.correctionMessage), <String>[
      'Use EdgeInsets.all(Theme.spacing.massive).',
      'Use EdgeInsets.only(left: 0, top: Theme.spacing.small).',
      'No value of Theme.spacing gives 7: add one to the theme, or use the nearest.',
    ]);
  }

  Future<void> test_aPaddingOfTheLayout() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving(
        value:
            '<Object>[const EdgeInsets.all(16), EdgeInsets.symmetric(horizontal: 10, vertical: 10), '
            'const EdgeInsetsDirectional.all(16)]',
      ),
      at: <String>[
        '^const EdgeInsets.all(16)^',
        '^EdgeInsets.symmetric(horizontal: 10, vertical: 10)^',
        '^const EdgeInsetsDirectional.all(16)^',
      ],
    );

    // Assert
    expect(result.diagnostics.map((diagnostic) => diagnostic.correctionMessage), <String>[
      'Use Theme.layout.page.',
      'Use Theme.layout.content.',
      'Use EdgeInsetsDirectional.all(Theme.spacing.medium).',
    ]);
  }

  Future<void> test_aThemeChangeAnimation() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving(
        value: 'const ThemeChangeAnimation.fade(duration: Duration(milliseconds: 300))',
        imports: "import 'package:fiber_app/mobile.dart' hide TextStyle, Color, FontWeight, EdgeInsets;\n",
      ),
      at: <String>['^const ThemeChangeAnimation.fade(duration: Duration(milliseconds: 300))^'],
    );

    // Assert
    expect(
      result.diagnostics.single.correctionMessage,
      'Use Theme.transitions.themeChange, or a transition added to Transitions.',
    );
  }

  Future<void> test_aSpace() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'const SizedBox(width: 16)'),
      at: <String>['^const SizedBox(width: 16)^'],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, 'Use Gap.medium(axis: Axis.horizontal).');
  }

  Future<void> test_aSpaceWithAKey() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving(value: "SizedBox(key: const Key('gap'), height: 16)"),
      at: <String>["^SizedBox(key: const Key('gap'), height: 16)^"],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, "Use Gap.medium(key: const Key('gap')).");
  }

  Future<void> test_aSizedBoxThatSizesAWidget() => assertInFile(
    file: _view,
    code: _viewGiving(
      value: '<Object>[const SizedBox(height: 16, child: Text("")), const SizedBox(width: 4, height: 4)]',
    ),
  );

  Future<void> test_aDurationOfAProvider() => assertInFile(
    file: 'src/features/home/home_provider.dart',
    code: 'const Duration timeout = Duration(seconds: 30);\n',
  );

  Future<void> test_aWidgetOfAScreen() => assertInFile(
    file: 'src/features/home/widgets/home_card.dart',
    code: "import 'package:material_ui/material_ui.dart';\n\nconst Object gap = SizedBox(height: 12);\n",
    at: <String>['^SizedBox(height: 12)^'],
  );

  Future<void> test_aGeneratedFile() => assertInFile(
    file: 'gen/widgets/extra/custom.dart',
    code: "import 'package:material_ui/material_ui.dart';\n\nconst Object gap = SizedBox(height: 12);\n",
  );

  Future<void> test_fixWritesAGap() async {
    // Arrange
    _generate(<String>['small', 'medium']);
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'const SizedBox(height: 16)'),
      at: <String>['^const SizedBox(height: 16)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving(value: 'const Gap.medium()', imports: "\nimport '../../../gen/widgets/widgets.g.dart';\n"),
    );
  }

  Future<void> test_fixKeepsTheKeyOfAGap() async {
    // Arrange
    _generate(<String>['medium']);
    await assertInFile(
      file: _view,
      code: _viewGiving(value: "SizedBox(key: const Key('gap'), width: 16)"),
      at: <String>["^SizedBox(key: const Key('gap'), width: 16)^"],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving(
        value: "Gap.medium(key: const Key('gap'), axis: Axis.horizontal)",
        imports: "\nimport '../../../gen/widgets/widgets.g.dart';\n",
      ),
    );
  }

  Future<void> test_fixWritesNoGapBeforeTheBuild() async {
    // Arrange
    _generate(<String>['small']);
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'const SizedBox(height: 16)'),
      at: <String>['^const SizedBox(height: 16)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixWritesARadiusOfTheTheme() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'const BorderRadius.circular(8)'),
      at: <String>['^const BorderRadius.circular(8)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving(
        value: 'BorderRadius.circular(Theme.radii.medium)',
        imports: "\nimport '../../../gen/theme/theme.g.dart';\n",
      ),
    );
  }

  Future<void> test_fixWritesARadiusOfEveryCorner() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'const BorderRadius.all(Radius.circular(8))'),
      at: <String>['^const BorderRadius.all(Radius.circular(8))^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving(
        value: 'BorderRadius.all(Radius.circular(Theme.radii.medium))',
        imports: "\nimport '../../../gen/theme/theme.g.dart';\n",
      ),
    );
  }

  Future<void> test_fixWritesAPaddingOfTheTheme() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'const EdgeInsets.symmetric(vertical: 12, horizontal: 16)'),
      at: <String>['^const EdgeInsets.symmetric(vertical: 12, horizontal: 16)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving(
        value: 'EdgeInsets.symmetric(vertical: Theme.spacing.small, horizontal: Theme.spacing.medium)',
        imports: "\nimport '../../../gen/theme/theme.g.dart';\n",
      ),
    );
  }

  Future<void> test_fixWritesAPaddingOfTheLayout() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'EdgeInsets.symmetric(horizontal: 16, vertical: 16)'),
      at: <String>['^EdgeInsets.symmetric(horizontal: 16, vertical: 16)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving(value: 'Theme.layout.page', imports: "\nimport '../../../gen/theme/theme.g.dart';\n"),
    );
  }

  Future<void> test_fixWritesADurationOfTheTheme() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'animate(duration: const Duration(milliseconds: 300))'),
      at: <String>['^const Duration(milliseconds: 300)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving(
        value: 'animate(duration: Theme.durations.normal)',
        imports: "\nimport '../../../gen/theme/theme.g.dart';\n",
      ),
    );
  }

  Future<void> test_fixReadsThePrefixOfTheTheme() async {
    // Arrange
    final written = newFile(
      '$testPackageLibPath/$_view',
      _viewGiving(value: 'BorderRadius.circular(8)', imports: "import '../../../gen/theme/theme.g.dart' as th;\n"),
    );
    result = await resolveFile(written.path);

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving(
        value: 'BorderRadius.circular(th.Theme.radii.medium)',
        imports: "import '../../../gen/theme/theme.g.dart' as th;\n",
      ),
    );
  }

  Future<void> test_fixIsNotOfferedInADefaultValue() async {
    // Arrange
    final written = newFile(
      '$testPackageLibPath/$_view',
      _viewGiving(value: '0').replaceFirst(
        'Object animate({',
        'Object other({Object radius = const BorderRadius.circular(8)}) => radius;\n\n  Object animate({',
      ),
    );
    result = await resolveFile(written.path);

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixIsNotOfferedForANumberOfNoValue() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'BorderRadius.circular(5)'),
      at: <String>['^BorderRadius.circular(5)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_aShadow() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'const BoxShadow(color: Color(0xFF000000), blurRadius: 8)'),
      at: <String>['^const BoxShadow(color: Color(0xFF000000), blurRadius: 8)^'],
    );

    // Assert
    expect(result.diagnostics.single.correctionMessage, 'Use Theme.shadows.<shadow>, or a shadow added to Shadows.');
  }

  Future<void> test_fixIsNotOfferedForAShadow() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'const BoxShadow(blurRadius: 8)'),
      at: <String>['^const BoxShadow(blurRadius: 8)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixWritesAnEasingOfTheTheme() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'animate(curve: const Cubic(0.2, 0.0, 0, 1.0))'),
      at: <String>['^const Cubic(0.2, 0.0, 0, 1.0)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving(
        value: 'animate(curve: Theme.easings.standard)',
        imports: "\nimport '../../../gen/theme/theme.g.dart';\n",
      ),
    );
  }

  Future<void> test_aCurveOfFlutterNoEasingGives() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'animate(curve: Curves.easeIn)'),
      at: <String>['^Curves.easeIn^'],
    );

    // Assert
    expect(
      result.diagnostics.single.correctionMessage,
      'No value of Theme.easings gives Curves.easeIn: add one to the theme, or use the nearest.',
    );
  }

  Future<void> test_aCurveOfFlutterNotGivenToACurve() => assertInFile(
    file: _view,
    code: _viewGiving(value: 'Curves.easeIn'),
  );

  Future<void> test_fixWritesABorderWidthOfTheTheme() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'const BorderSide(width: 2)'),
      at: <String>['^const BorderSide(width: 2)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving(
        value: 'BorderSide(width: Theme.borders.thick)',
        imports: "\nimport '../../../gen/theme/theme.g.dart';\n",
      ),
    );
  }

  Future<void> test_aBorderOfNoValue() async {
    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'Border.all(width: 5)'),
      at: <String>['^Border.all(width: 5)^'],
    );

    // Assert
    expect(
      result.diagnostics.single.correctionMessage,
      'No value of Theme.borders gives 5: add one to the theme, or use the nearest.',
    );
  }

  Future<void> test_fixWritesAnOpacityOfTheTheme() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'const Opacity(opacity: 0.38)'),
      at: <String>['^const Opacity(opacity: 0.38)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving(
        value: 'Opacity(opacity: Theme.opacities.disabled)',
        imports: "\nimport '../../../gen/theme/theme.g.dart';\n",
      ),
    );
  }

  Future<void> test_fixWritesTheAlphaOfAColor() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: _viewFading(alpha: '0.32'),
      at: <String>['^color.withValues(alpha: 0.32)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewFading(alpha: 'Theme.opacities.scrim', imports: "\nimport '../../../gen/theme/theme.g.dart';\n"),
    );
  }

  Future<void> test_anOpacityThatHides() => assertInFile(
    file: _view,
    code: _viewGiving(value: 'const Opacity(opacity: 0)'),
  );

  Future<void> test_anAlphaThatShows() => assertInFile(
    file: _view,
    code: _viewFading(alpha: '1'),
  );

  Future<void> test_fixWritesAnIconSizeOfTheTheme() async {
    // Arrange
    newFile('$testPackageLibPath/gen/widgets/icon.g.dart', _icon);
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'const Icon.heart(size: 32)', imports: "import '../../../gen/widgets/icon.g.dart';\n"),
      at: <String>['^const Icon.heart(size: 32)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: UseThemeValue.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _viewGiving(
        value: 'Icon.heart(size: Theme.sizes.icon.large)',
        imports: "import '../../../gen/theme/theme.g.dart';\nimport '../../../gen/widgets/icon.g.dart';\n",
      ),
    );
  }

  Future<void> test_anIconSizeOfNoValue() async {
    // Arrange
    newFile('$testPackageLibPath/gen/widgets/icon.g.dart', _icon);

    // Act
    await assertInFile(
      file: _view,
      code: _viewGiving(value: 'const Icon.heart(size: 20)', imports: "import '../../../gen/widgets/icon.g.dart';\n"),
      at: <String>['^const Icon.heart(size: 20)^'],
    );

    // Assert
    expect(
      result.diagnostics.single.correctionMessage,
      'No value of Theme.sizes.<icon sizes> gives 20: add one to the theme, or use the nearest.',
    );
  }
}
