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

/// The theme library of a family of `fiber_app`, reduced to the classes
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
}

final class ThemeFont {
  const ThemeFont({required Font android, required Font ios});
  const ThemeFont.all(Font font);
  TextStyle get style => const TextStyle();
}

abstract base class FiberActionColors {
  const FiberActionColors();
  Color get primary;
}

abstract base class FiberBackgroundColors {
  const FiberBackgroundColors();
  Color get primary;
}

abstract base class FiberTextColors {
  const FiberTextColors();
  Color get primary;
}

abstract base class FiberColors {
  const FiberColors();
  FiberActionColors get action;
  FiberBackgroundColors get background;
  FiberTextColors get text;
}

abstract base class FiberFonts {
  const FiberFonts();
  ThemeFontFamily get family;
}

enum FiberPlatform { android, ios }

abstract base class FiberInteraction {
  const FiberInteraction();
  double get scrollbarThickness => 4;
  Color get pressed => const Color(0);
  Color get hovered => const Color(0);
  Color get focused => const Color(0);
  FiberPlatform get platform => FiberPlatform.android;
  Color brandAt(double opacity) => const Color(0);
}

abstract base class FiberSpacing {
  const FiberSpacing();
}

abstract base class FiberRadii {
  const FiberRadii();
}

abstract base class FiberBorders {
  const FiberBorders();
}

abstract base class FiberShadows {
  const FiberShadows();
}

abstract base class FiberOpacities {
  const FiberOpacities();
}

abstract base class FiberSizes {
  const FiberSizes();
}

abstract base class FamilyIconSizes {
  const FamilyIconSizes();
  double get standard => 24;
}

abstract base class FiberIconSizes extends FamilyIconSizes {
  const FiberIconSizes();
}

abstract base class FiberDurations {
  const FiberDurations();
}

abstract base class FiberEasings {
  const FiberEasings();
}

abstract base class FiberLayout {
  const FiberLayout();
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

abstract base class FiberTransitions {
  const FiberTransitions();
  ThemeChangeAnimation get themeChange;
}

abstract base class FiberSurfaces {
  const FiberSurfaces();
}

final class FiberSurfaceStyle {
  const FiberSurfaceStyle({FiberScaleFeedback? scale});
  FiberSurfaceStyle merge(FiberSurfaceStyle? other) => this;
}

final class FiberScaleFeedback {
  const FiberScaleFeedback({required double scale});
}

final class FiberSpringMotion {
  const FiberSpringMotion({required Duration duration, double bounce = 0});
}

abstract base class FiberSprings {
  const FiberSprings();
  FiberSpringMotion get fastSpatial;
}

abstract base class FiberTheme {
  const FiberTheme({
    required FiberColors colors,
    required FiberFonts fonts,
    required FiberInteraction interaction,
    required FiberSpacing spacing,
    required FiberRadii radii,
    required FiberBorders borders,
    required FiberShadows shadows,
    required FiberOpacities opacities,
    required FiberSizes sizes,
    required FiberDurations durations,
    required FiberEasings easings,
    required FiberLayout layout,
    required FiberTransitions transitions,
    FiberSprings? springs,
  });
}
''';

/// The theme of an app, its fourteen files and its springs and surfaces, as `fiber create --families mobile`
/// writes them, each value cut to a few, by file name.
const Map<String, String> themeFiles = <String, String>{
  'borders.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Borders extends FiberBorders {
  const Borders();

  double get thin => 1;

  double get thick => 2;

  double get focus => 3;
}
''',
  'colors.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Colors extends FiberColors {
  const Colors();

  @override
  ActionColors get action => const ActionColors();

  @override
  BackgroundColors get background => const BackgroundColors();

  @override
  TextColors get text => const TextColors();

  FeedbackColors get feedback => const FeedbackColors();
}

final class ActionColors extends FiberActionColors {
  const ActionColors();

  @override
  Color get primary => const ThemeColor(light: Color(0xFFFA062B), dark: Color(0xFFFA062B)).color;

  Color get highlight => primary.withValues(alpha: 0.5);
}

final class BackgroundColors extends FiberBackgroundColors {
  const BackgroundColors();

  @override
  Color get primary => const ThemeColor(light: Color(0xFFF2F1F6), dark: Color(0xFF0B0B0C)).color;
}

final class TextColors extends FiberTextColors {
  const TextColors();

  @override
  Color get primary => const ThemeColor(light: Color(0xFF1C1D27), dark: Color(0xFFF1F2F4)).color;
}

final class FeedbackColors {
  const FeedbackColors();

  Color get error => const ThemeColor(light: Color(0xFFE34F45), dark: Color(0xFFE34F45)).color;
}
''',
  'durations.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Durations extends FiberDurations {
  const Durations();

  Duration get fast => const Duration(milliseconds: 250);

  Duration get normal => const Duration(milliseconds: 300);

  Duration get slow => const Duration(milliseconds: 500);
}
''',
  'easings.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Easings extends FiberEasings {
  const Easings();

  Curve get standard => const Cubic(0.2, 0, 0, 1);

  Curve get enter => const Cubic(0, 0, 0, 1);

  Curve get exit => const Cubic(0.3, 0, 1, 1);
}
''',
  'fonts.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Fonts extends FiberFonts {
  const Fonts();

  @override
  ThemeFontFamily get family => FontFamily.inter;

  TextStyle get title1 => const ThemeFont(
    android: Font(size: 28, weight: FontWeight.w700, height: 33 / 28, letterSpacing: 0),
    ios: Font(size: 34, weight: FontWeight.w700, height: 41 / 34, letterSpacing: 0),
  ).style;

  TextStyle get body1 =>
      const ThemeFont.all(Font(size: 18, weight: FontWeight.w400, height: 24 / 18, letterSpacing: 0)).style;
}
''',
  'interaction.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Interaction extends FiberInteraction {
  const Interaction();

  double get scrollbarThickness => 4;

  Color get pressed => brandAt(0.16);

  Color get hovered => brandAt(0.08);

  Color get focused => brandAt(0.12);
}
''',
  'layout.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Layout extends FiberLayout {
  const Layout();

  EdgeInsets get page => const EdgeInsets.all(16);

  EdgeInsets get content => const EdgeInsets.all(10);
}
''',
  'opacities.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Opacities extends FiberOpacities {
  const Opacities();

  double get disabled => 0.38;

  double get scrim => 0.32;

  double get highlight => 0.5;
}
''',
  'radii.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Radii extends FiberRadii {
  const Radii();

  double get small => 4;

  double get medium => 8;

  double get full => 999;
}
''',
  'shadows.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Shadows extends FiberShadows {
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
  'sizes.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Sizes extends FiberSizes {
  const Sizes();

  IconSizes get icon => const IconSizes();

  ControlSizes get control => const ControlSizes();
}

final class IconSizes extends FiberIconSizes {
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
  'spacing.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Spacing extends FiberSpacing {
  const Spacing();

  double get none => 0;

  double get small => 12;

  double get medium => 16;

  double get massive => 64;
}
''',
  'theme.dart': '''
import 'package:fiber_app/theme/mobile.dart';

import 'borders.dart';
import 'colors.dart';
import 'durations.dart';
import 'easings.dart';
import 'fonts.dart';
import 'interaction.dart';
import 'layout.dart';
import 'opacities.dart';
import 'radii.dart';
import 'shadows.dart';
import 'sizes.dart';
import 'spacing.dart';
import 'springs.dart';
import 'surfaces.dart';
import 'transitions.dart';

final class Theme extends FiberTheme {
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
  static const Surfaces surfaces = Surfaces();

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
  'springs.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Springs extends FiberSprings {
  const Springs();

  @override
  FiberSpringMotion get fastSpatial => const FiberSpringMotion(duration: Duration(milliseconds: 150), bounce: 0.1);
}
''',
  'surfaces.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Surfaces extends FiberSurfaces {
  const Surfaces();

  FiberSurfaceStyle get pressable => const FiberSurfaceStyle();

  FiberSurfaceStyle get bounceable => const FiberSurfaceStyle(scale: FiberScaleFeedback(scale: 0.96));

  FiberSurfaceStyle get card => pressable.merge(bounceable);
}
''',
  'transitions.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Transitions extends FiberTransitions {
  const Transitions();

  @override
  ThemeChangeAnimation get themeChange => const ThemeChangeAnimation.circle(duration: Duration(milliseconds: 300));
}
''',
};

/// A test of one rule of the theme: the package under test is an app,
/// with `lib/main.dart`, its theme in `lib/src/common/theme/` as
/// [themeFiles] writes it, and `package:fiber_app/theme/mobile.dart`
/// reduced to the classes the theme reads.
///
/// ```dart
/// await assertInFile(file: themeFile('spacing.dart'), code: '...', at: <String>['^size16^']);
/// ```
abstract base class ThemeRuleTest extends AppRuleTest {
  @override
  void setUp() {
    super.setUp();
    newPackage('fiber_app').addFile('lib/theme/mobile.dart', themeLibrary);
    newFile('$testPackageLibPath/main.dart', 'void main() {}\n');
  }

  /// The path of the file [name] of the theme, from `lib/`.
  String themeFile(String name) => 'src/common/theme/$name';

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
