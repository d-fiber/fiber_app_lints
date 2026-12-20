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

abstract base class BaseButtons {
  const BaseButtons();
}

final class ButtonStyle {
  const ButtonStyle({double? height});
}

final class IconButtonStyle {
  const IconButtonStyle({double? size});
}

abstract base class BaseSwitches {
  const BaseSwitches();
}

final class SwitchStyle {
  const SwitchStyle();
}

abstract base class BaseCheckboxes {
  const BaseCheckboxes();
}

final class CheckboxStyle {
  const CheckboxStyle();
}

abstract base class BaseRadios {
  const BaseRadios();
}

final class RadioStyle {
  const RadioStyle();
}

abstract base class BaseSegmentedControls {
  const BaseSegmentedControls();
}

final class SegmentedControlStyle {
  const SegmentedControlStyle();
}

abstract base class BaseSurfaces {
  const BaseSurfaces();
}

final class SurfaceStyle {
  const SurfaceStyle({ScaleFeedback? scale});
  SurfaceStyle merge(SurfaceStyle? other) => this;
}

final class ScaleFeedback {
  const ScaleFeedback({required double scale});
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

/// The theme of an app, its fourteen files and its springs, as `fiber create --families mobile` writes them, each value
/// cut to a few, by file name.
const Map<String, String> themeFiles = <String, String>{
  'borders.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Borders extends BaseBorders {
  const Borders();

  double get thin => 1;

  double get thick => 2;

  double get focus => 3;
}
''',
  'colors.dart': '''
import 'package:fiber_app/theme/mobile.dart';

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
  'durations.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Durations extends BaseDurations {
  const Durations();

  Duration get fast => const Duration(milliseconds: 250);

  Duration get normal => const Duration(milliseconds: 300);

  Duration get slow => const Duration(milliseconds: 500);
}
''',
  'easings.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Easings extends BaseEasings {
  const Easings();

  Curve get standard => const Cubic(0.2, 0, 0, 1);

  Curve get enter => const Cubic(0, 0, 0, 1);

  Curve get exit => const Cubic(0.3, 0, 1, 1);
}
''',
  'fonts.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Fonts extends BaseFonts {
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

final class Interaction extends BaseInteraction {
  const Interaction();

  double get scrollbarThickness => 4;

  Color get pressed => brandAt(0.16);

  Color get hovered => brandAt(0.08);

  Color get focused => brandAt(0.12);
}
''',
  'layout.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Layout extends BaseLayout {
  const Layout();

  EdgeInsets get page => const EdgeInsets.all(16);

  EdgeInsets get content => const EdgeInsets.all(10);
}
''',
  'opacities.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Opacities extends BaseOpacities {
  const Opacities();

  double get disabled => 0.38;

  double get scrim => 0.32;

  double get highlight => 0.5;
}
''',
  'radii.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Radii extends BaseRadii {
  const Radii();

  double get small => 4;

  double get medium => 8;

  double get full => 999;
}
''',
  'shadows.dart': '''
import 'package:fiber_app/theme/mobile.dart';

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
  'sizes.dart': '''
import 'package:fiber_app/theme/mobile.dart';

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
  'spacing.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Spacing extends BaseSpacing {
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
import 'transitions.dart';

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
  'springs.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Springs extends BaseSprings {
  const Springs();

  @override
  SpringMotion get fastSpatial => const SpringMotion(duration: Duration(milliseconds: 150), bounce: 0.1);
}
''',
  'transitions.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Transitions extends BaseTransitions {
  const Transitions();

  @override
  ThemeChangeAnimation get themeChange => const ThemeChangeAnimation.circle(duration: Duration(milliseconds: 300));
}
''',
};

/// The styles of the generated widgets of the app, as fiber forge writes them in `lib/gen/widgets/styles/` from
/// [themeFiles], each cut to a few values, by file name.
const Map<String, String> styleFiles = <String, String>{
  'buttons.g.dart': '''
import 'package:fiber_app/theme/mobile.dart';

import '../../../src/common/theme/sizes.dart';

final class Buttons extends BaseButtons {
  const Buttons();

  ButtonStyle get primary => const ButtonStyle(height: 48);

  IconButtonStyle get plain => IconButtonStyle(size: const Sizes().icon.medium);
}
''',
  'checkboxes.g.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Checkboxes extends BaseCheckboxes {
  const Checkboxes();

  CheckboxStyle get standard => const CheckboxStyle();
}
''',
  'radios.g.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Radios extends BaseRadios {
  const Radios();

  RadioStyle get standard => const RadioStyle();
}
''',
  'segmented_controls.g.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class SegmentedControls extends BaseSegmentedControls {
  const SegmentedControls();

  SegmentedControlStyle get standard => const SegmentedControlStyle();
}
''',
  'surfaces.g.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Surfaces extends BaseSurfaces {
  const Surfaces();

  SurfaceStyle get pressable => const SurfaceStyle();

  SurfaceStyle get bounceable => const SurfaceStyle(scale: ScaleFeedback(scale: 0.96));

  SurfaceStyle get card => pressable.merge(bounceable);
}
''',
  'switches.g.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Switches extends BaseSwitches {
  const Switches();

  SwitchStyle get standard => const SwitchStyle();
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

  /// The path of the generated style [name], from `lib/`.
  String styleFile(String name) => 'gen/widgets/styles/$name';

  /// Writes every file of [themeFiles] but those of [except], and every style of [styleFiles].
  void writeTheme({List<String> except = const <String>[]}) {
    for (final MapEntry(key: name, value: code) in themeFiles.entries) {
      if (!except.contains(name)) newFile('$testPackageLibPath/${themeFile(name)}', code);
    }
    for (final MapEntry(key: name, value: code) in styleFiles.entries) {
      newFile('$testPackageLibPath/${styleFile(name)}', code);
    }
  }

  /// Asserts that [rule] reports nothing on any file of [themeFiles] nor of [styleFiles].
  Future<void> assertThemeIsClean() async {
    writeTheme();
    for (final name in themeFiles.keys) {
      await assertDiagnosticsInFile('$testPackageLibPath/${themeFile(name)}', <ExpectedDiagnostic>[]);
    }
    for (final name in styleFiles.keys) {
      await assertDiagnosticsInFile('$testPackageLibPath/${styleFile(name)}', <ExpectedDiagnostic>[]);
    }
  }
}
