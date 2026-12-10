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

export 'package:flutter/widgets.dart' show Color, EdgeInsets, FontWeight, TextDecoration, TextStyle, Widget;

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
  const Font({required double size, FontWeight weight = FontWeight.w400, double? height, double letterSpacing = 0});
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
  TextStyle get body1;
}

enum FiberPlatform { android, ios }

abstract base class FiberInteraction {
  const FiberInteraction();
  double get scrollbarThickness;
  Color get pressed;
  Color get hovered;
  Color get focused;
  FiberPlatform get platform => FiberPlatform.android;
  Color brandAt(double opacity) => const Color(0);
}

abstract base class FiberSpacing {
  const FiberSpacing();
}

abstract base class FiberRadii {
  const FiberRadii();
}

abstract base class FiberDurations {
  const FiberDurations();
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

abstract base class FiberTheme {
  const FiberTheme({
    required FiberColors colors,
    required FiberFonts fonts,
    required FiberInteraction interaction,
    required FiberSpacing spacing,
    required FiberRadii radii,
    required FiberDurations durations,
    required FiberLayout layout,
    required FiberTransitions transitions,
  });
}
''';

/// The theme of an app, its nine files as `fiber create --families mobile`
/// writes them, each value cut to a few, by file name.
const Map<String, String> themeFiles = <String, String>{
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

  Color get highlight => primary.withAlpha(125);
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
  'fonts.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Fonts extends FiberFonts {
  const Fonts();

  @override
  ThemeFontFamily get family => FontFamily.inter;

  TextStyle get title1 => const ThemeFont(
    android: Font(size: 28, weight: FontWeight.w700),
    ios: Font(size: 34, weight: FontWeight.w700),
  ).style;

  @override
  TextStyle get body1 => const ThemeFont.all(Font(size: 18)).style;
}
''',
  'interaction.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Interaction extends FiberInteraction {
  const Interaction();

  @override
  double get scrollbarThickness => 4;

  @override
  Color get pressed => brandAt(0.16);

  @override
  Color get hovered => brandAt(0.08);

  @override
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
  'radii.dart': '''
import 'package:fiber_app/theme/mobile.dart';

final class Radii extends FiberRadii {
  const Radii();

  double get small => 4;

  double get medium => 8;

  double get full => 999;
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

import 'colors.dart';
import 'durations.dart';
import 'fonts.dart';
import 'interaction.dart';
import 'layout.dart';
import 'radii.dart';
import 'spacing.dart';
import 'transitions.dart';

final class Theme extends FiberTheme {
  static const Colors colors = Colors();
  static const Fonts fonts = Fonts();
  static const Interaction interaction = Interaction();
  static const Spacing spacing = Spacing();
  static const Radii radii = Radii();
  static const Durations durations = Durations();
  static const Layout layout = Layout();
  static const Transitions transitions = Transitions();

  const Theme()
    : super(
        colors: colors,
        fonts: fonts,
        interaction: interaction,
        spacing: spacing,
        radii: radii,
        durations: durations,
        layout: layout,
        transitions: transitions,
      );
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
