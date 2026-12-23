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

// `ExpectedDiagnostic` is not exported by the public library.
// ignore: implementation_imports
import 'package:analyzer_testing/src/analysis_rule/pub_package_resolution.dart' show ExpectedDiagnostic;

import 'app_rule_test_base.dart';

/// The theme of the mobile family of `fiber_app`, reduced to the classes
/// the files of the theme extend and build their values with.
const String themeLibrary = '''
import 'package:flutter/widgets.dart';

export 'package:flutter/widgets.dart'
    show BoxShadow, Color, Cubic, Curve, EdgeInsets, FontWeight, Offset, TextDecoration, TextStyle, Widget;

abstract interface class ThemeFontFamily {}

enum FontFamily implements ThemeFontFamily { system, inter }

final class ThemeColor {
  const ThemeColor({required this.light, required this.dark});
  const ThemeColor.both(Color color) : light = color, dark = color;
  final Color light;
  final Color dark;
  Color get color => light;
}

final class Font {
  const Font({
    required double size,
    required FontWeight weight,
    required double? height,
    required double letterSpacing,
    ThemeFontFamily? family,
  });
  TextStyle get style => const TextStyle();
}

final class MobileValue<T> {
  const MobileValue({required this.android, required this.ios});
  final T android;
  final T ios;
  T get current => android;
}

abstract base class BaseActionColors {
  const BaseActionColors();
  Color get primary;
}

abstract base class BaseBackgroundColors {
  const BaseBackgroundColors();
  Color get primary;
}

abstract base class BaseTextColors {
  const BaseTextColors();
  Color get primary;
}

abstract base class BaseColors {
  const BaseColors();
  BaseActionColors get action;
  BaseBackgroundColors get background;
  BaseTextColors get text;
}

abstract base class BaseFonts {
  const BaseFonts();
  ThemeFontFamily get family;
}

enum DevicePlatform { android, ios }

abstract base class BaseInteraction {
  const BaseInteraction();
  double get scrollbarThickness => 4;
  Color get pressed => const Color(0);
  Color get hovered => const Color(0);
  Color get focused => const Color(0);
  DevicePlatform get platform => DevicePlatform.android;
  Color brandAt(double opacity) => const Color(0);
}

abstract base class BaseSpacing {
  const BaseSpacing();
}

abstract base class BaseRadii {
  const BaseRadii();
}

abstract base class BaseBorders {
  const BaseBorders();
}

abstract base class BaseShadows {
  const BaseShadows();
}

abstract base class BaseOpacities {
  const BaseOpacities();
}

abstract base class BaseSizes {
  const BaseSizes();
}

abstract base class FamilyIconSizes {
  const FamilyIconSizes();
  double get standard => 24;
}

abstract base class BaseIconSizes extends FamilyIconSizes {
  const BaseIconSizes();
}

abstract base class BaseDurations {
  const BaseDurations();
}

abstract base class BaseEasings {
  const BaseEasings();
}

abstract base class BaseLayout {
  const BaseLayout();
}

final class ThemeChangeFrame {
  const ThemeChangeFrame();
  double get progress => 0;
  Widget get previousScreen => const SizedBox();
}

final class ThemeChangeAnimation {
  const ThemeChangeAnimation.circle({required Duration duration});
  const ThemeChangeAnimation.fade({required Duration duration});
  const ThemeChangeAnimation.custom({required Widget Function(ThemeChangeFrame frame) builder, required Duration duration});
}

abstract base class BaseTransitions {
  const BaseTransitions();
  ThemeChangeAnimation get themeChange;
}

final class SpringMotion {
  const SpringMotion({required Duration duration, double bounce = 0});
}

abstract base class BaseSprings {
  const BaseSprings();
  SpringMotion get fastSpatial;
}

abstract base class BaseTheme {
  const BaseTheme({
    required BaseColors colors,
    required BaseFonts fonts,
    required BaseInteraction interaction,
    required BaseSpacing spacing,
    required BaseRadii radii,
    required BaseBorders borders,
    required BaseShadows shadows,
    required BaseOpacities opacities,
    required BaseSizes sizes,
    required BaseDurations durations,
    required BaseEasings easings,
    required BaseLayout layout,
    required BaseTransitions transitions,
    BaseSprings? springs,
  });
}
''';

/// The theme of an app, its fourteen files and its springs, as fiber forge generates them for `--families mobile`, each value
/// cut to a few, by file name.
const Map<String, String> themeFiles = <String, String>{
  'borders.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Borders extends BaseBorders {
  const Borders();

  double get thin => 1;

  double get thick => 2;

  double get focus => 3;
}
''',
  'colors.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Colors extends BaseColors {
  const Colors();

  @override
  ActionColors get action => const ActionColors();

  @override
  BackgroundColors get background => const BackgroundColors();

  @override
  TextColors get text => const TextColors();

  FeedbackColors get feedback => const FeedbackColors();
}

final class ActionColors extends BaseActionColors {
  const ActionColors();

  @override
  Color get primary => const ThemeColor(light: Color(0xFFFA062B), dark: Color(0xFFFA062B)).color;

  Color get highlight => primary.withValues(alpha: 0.5);
}

final class BackgroundColors extends BaseBackgroundColors {
  const BackgroundColors();

  @override
  Color get primary => const ThemeColor(light: Color(0xFFF2F1F6), dark: Color(0xFF0B0B0C)).color;
}

final class TextColors extends BaseTextColors {
  const TextColors();

  @override
  Color get primary => const ThemeColor(light: Color(0xFF1C1D27), dark: Color(0xFFF1F2F4)).color;
}

final class FeedbackColors {
  const FeedbackColors();

  Color get error => const ThemeColor(light: Color(0xFFE34F45), dark: Color(0xFFE34F45)).color;
}
''',
  'durations.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Durations extends BaseDurations {
  const Durations();

  Duration get fast => const Duration(milliseconds: 250);

  Duration get normal => const Duration(milliseconds: 300);

  Duration get slow => const Duration(milliseconds: 500);
}
''',
  'easings.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Easings extends BaseEasings {
  const Easings();

  Curve get standard => const Cubic(0.2, 0, 0, 1);

  Curve get enter => const Cubic(0, 0, 0, 1);

  Curve get exit => const Cubic(0.3, 0, 1, 1);
}
''',
  'fonts.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Fonts extends BaseFonts {
  const Fonts();

  @override
  ThemeFontFamily get family => FontFamily.inter;

  TextStyle get title1 => const MobileValue<Font>(
    android: Font(size: 28, weight: FontWeight.w700, height: 33 / 28, letterSpacing: 0),
    ios: Font(size: 34, weight: FontWeight.w700, height: 41 / 34, letterSpacing: 0),
  ).current.style;

  TextStyle get body1 => const Font(size: 18, weight: FontWeight.w400, height: 24 / 18, letterSpacing: 0).style;
}
''',
  'interaction.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Interaction extends BaseInteraction {
  const Interaction();

  double get scrollbarThickness => 4;

  Color get pressed => brandAt(0.16);

  Color get hovered => brandAt(0.08);

  Color get focused => brandAt(0.12);
}
''',
  'layout.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Layout extends BaseLayout {
  const Layout();

  EdgeInsets get page => const EdgeInsets.all(16);

  EdgeInsets get content => const EdgeInsets.all(10);
}
''',
  'opacities.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Opacities extends BaseOpacities {
  const Opacities();

  double get disabled => 0.38;

  double get scrim => 0.32;

  double get highlight => 0.5;
}
''',
  'radii.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Radii extends BaseRadii {
  const Radii();

  double get small => 4;

  double get medium => 8;

  double get full => 999;
}
''',
  'shadows.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Shadows extends BaseShadows {
  const Shadows();

  List<BoxShadow> get card => <BoxShadow>[
    BoxShadow(
      color: const ThemeColor(light: Color(0x1F000000), dark: Color(0x52000000)).color,
      offset: const Offset(0, 1),
      blurRadius: 3,
    ),
  ];

  List<BoxShadow> get raised => <BoxShadow>[
    BoxShadow(
      color: const ThemeColor(light: Color(0x1F000000), dark: Color(0x52000000)).color,
      offset: const Offset(0, 2),
      blurRadius: 6,
    ),
  ];
}
''',
  'sizes.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Sizes extends BaseSizes {
  const Sizes();

  IconSizes get icon => const IconSizes();

  ControlSizes get control => const ControlSizes();
}

final class IconSizes extends BaseIconSizes {
  const IconSizes();

  double get small => 16;

  double get medium => 24;

  double get large => 32;
}

final class ControlSizes {
  const ControlSizes();

  double get small => 36;

  double get medium => 48;
}
''',
  'spacing.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Spacing extends BaseSpacing {
  const Spacing();

  double get none => 0;

  double get small => 12;

  double get medium => 16;

  double get massive => 64;
}
''',
  'theme.g.dart': '''
import 'package:fiber_app/mobile.dart';

import 'borders.g.dart';
import 'colors.g.dart';
import 'durations.g.dart';
import 'easings.g.dart';
import 'fonts.g.dart';
import 'interaction.g.dart';
import 'layout.g.dart';
import 'opacities.g.dart';
import 'radii.g.dart';
import 'shadows.g.dart';
import 'sizes.g.dart';
import 'spacing.g.dart';
import 'springs.g.dart';
import 'transitions.g.dart';

final class Theme extends BaseTheme {
  static const Colors colors = Colors();
  static const Fonts fonts = Fonts();
  static const Interaction interaction = Interaction();
  static const Spacing spacing = Spacing();
  static const Radii radii = Radii();
  static const Borders borders = Borders();
  static const Shadows shadows = Shadows();
  static const Opacities opacities = Opacities();
  static const Sizes sizes = Sizes();
  static const Durations durations = Durations();
  static const Easings easings = Easings();
  static const Layout layout = Layout();
  static const Transitions transitions = Transitions();
  static const Springs springs = Springs();

  const Theme()
    : super(
        colors: colors,
        fonts: fonts,
        interaction: interaction,
        spacing: spacing,
        radii: radii,
        borders: borders,
        shadows: shadows,
        opacities: opacities,
        sizes: sizes,
        durations: durations,
        easings: easings,
        layout: layout,
        transitions: transitions,
        springs: springs,
      );
}
''',
  'springs.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Springs extends BaseSprings {
  const Springs();

  @override
  SpringMotion get fastSpatial => const SpringMotion(duration: Duration(milliseconds: 150), bounce: 0.1);
}
''',
  'transitions.g.dart': '''
import 'package:fiber_app/mobile.dart';

final class Transitions extends BaseTransitions {
  const Transitions();

  @override
  ThemeChangeAnimation get themeChange => const ThemeChangeAnimation.circle(duration: Duration(milliseconds: 300));
}
''',
};

/// A test of one rule of the theme: the package under test is an app,
/// with `lib/main.dart`, its theme in `lib/gen/theme/` as [themeFiles]
/// writes it, and `package:fiber_app/mobile.dart` exporting the classes
/// the theme reads.
///
/// ```dart
/// await assertInFile(file: themeFile('spacing.g.dart'), code: '...', at: <String>['^size16^']);
/// ```
abstract base class ThemeRuleTest extends AppRuleTest {
  @override
  void setUp() {
    super.setUp();
    newPackage('fiber_app')
      ..addFile('lib/src/theme/theme.dart', themeLibrary)
      ..addFile('lib/mobile.dart', "${fiberAppEntry}export 'src/theme/theme.dart';\n");
    newFile('$testPackageLibPath/main.dart', 'void main() {}\n');
  }

  /// The path of the file [name] of the theme, from `lib/`.
  String themeFile(String name) => 'gen/theme/$name';

  /// Writes every file of [themeFiles] but those of [except].
  void writeTheme({List<String> except = const <String>[]}) {
    for (final MapEntry(key: name, value: code) in themeFiles.entries) {
      if (!except.contains(name)) newFile('$testPackageLibPath/${themeFile(name)}', code);
    }
  }

  /// Asserts that [rule] reports nothing on any file of [themeFiles].
  Future<void> assertThemeIsClean() async {
    writeTheme();
    for (final name in themeFiles.keys) {
      await assertDiagnosticsInFile('$testPackageLibPath/${themeFile(name)}', <ExpectedDiagnostic>[]);
    }
  }
}
