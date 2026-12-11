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

import 'dart:convert';
import 'dart:io';

import 'package:fiber_app_lints/theme.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../support/theme_rule_test_base.dart';

/// The few classes of Flutter the theme and the generated widgets read.
const String _flutter = '''
abstract class Widget {
  const Widget({Key? key});
}

class Key {
  const Key(String value);
}

enum Axis { horizontal, vertical }

class Color {
  const Color(this.value);
  final int value;
  Color withAlpha(int alpha) => Color(alpha);
}

class FontWeight {
  const FontWeight._(this.value);
  final int value;
  static const FontWeight w400 = FontWeight._(400);
  static const FontWeight w700 = FontWeight._(700);
}

class TextDecoration {
  const TextDecoration._();
}

class TextStyle {
  const TextStyle({this.color});
  final Color? color;
}

class EdgeInsets {
  const EdgeInsets.all(double value);
}

class SizedBox extends Widget {
  const SizedBox();
}
''';

/// A generated `Gap`, with a constructor for each of [names], each reading
/// its space, as `fiber build` writes it.
String _gap(List<String> names) =>
    "import 'package:flutter/widgets.dart';\n\n"
    "import '../../../src/common/theme/theme.dart';\n\n"
    'final class Gap extends Widget {\n'
    '${names.map((name) => '  const Gap.$name({super.key});\n').join()}'
    '}\n\n'
    '${names.map((name) => 'double _$name() => Theme.spacing.$name;\n').join()}';

/// An app in a temporary folder: its theme, its generated `Gap`, and the
/// screens of [screens], by path from `lib/`.
Directory _app({Map<String, String> screens = const <String, String>{}, Map<String, String> theme = themeFiles}) {
  final root = Directory.systemTemp.createTempSync('unused_theme_values');
  void write(String path, String content) => File(p.join(root.path, path))
    ..createSync(recursive: true)
    ..writeAsStringSync(content);
  write('flutter/lib/widgets.dart', _flutter);
  write('fiber_app/lib/theme/mobile.dart', themeLibrary);
  write('app/pubspec.yaml', 'name: app\n');
  write(
    'app/.dart_tool/package_config.json',
    jsonEncode(<String, Object>{
      'configVersion': 2,
      'packages': <Object>[
        for (final name in const <String>['app', 'fiber_app', 'flutter'])
          <String, String>{
            'name': name,
            'rootUri': name == 'app' ? '../' : p.toUri(p.join(root.path, name)).toString(),
            'packageUri': 'lib/',
          },
      ],
    }),
  );
  for (final MapEntry(key: name, value: code) in theme.entries) {
    write('app/lib/src/common/theme/$name', code);
  }
  write('app/lib/gen/widgets/layout/gap.g.dart', _gap(const <String>['none', 'small', 'medium', 'massive']));
  for (final MapEntry(key: path, value: code) in screens.entries) {
    write('app/lib/$path', code);
  }
  addTearDown(() => root.deleteSync(recursive: true));
  return Directory(p.join(root.path, 'app'));
}

/// A screen that reads [reads], each a statement of its function.
String _screen(List<String> reads, {String imports = ''}) =>
    "import '../../common/theme/theme.dart';\n"
    '$imports\n'
    'void look() {\n'
    '${reads.map((read) => '  $read;\n').join()}'
    '}\n';

Future<List<String>> _unusedOf(Directory app) async => <String>[
  for (final value in await UnusedThemeValues.find(package: app.path)) value.read,
];

void main() {
  test('a value read by no file is unused, a value Fiber reads never is', () async {
    // Arrange
    final app = _app();

    // Act
    final unused = await _unusedOf(app);

    // Assert
    expect(
      unused,
      containsAll(<String>['Theme.spacing.small', 'Theme.radii.small', 'Theme.durations.fast', 'Theme.fonts.body1']),
    );
    expect(unused, isNot(contains('Theme.fonts.family')));
    expect(unused, isNot(contains('Theme.interaction.pressed')));
    expect(unused, isNot(contains('Theme.interaction.scrollbarThickness')));
  });

  test('a padding of the layout read by no file is unused, the change of mode of the transitions never is', () async {
    // Arrange
    final app = _app(
      screens: <String, String>{
        'src/features/home/home_view.dart': _screen(<String>['Theme.layout.page']),
      },
    );

    // Act
    final unused = await _unusedOf(app);

    // Assert
    expect(unused, contains('Theme.layout.content'));
    expect(unused, isNot(contains('Theme.layout.page')));
    expect(unused, isNot(contains('Theme.transitions.themeChange')));
  });

  test('the per-value reads of the generated widgets do not count, their constructors do', () async {
    // Arrange
    final app = _app(
      screens: <String, String>{
        'src/features/home/home_view.dart': _screen(<String>[
          'const Gap.medium()',
        ], imports: "import '../../../gen/widgets/layout/gap.g.dart';\n"),
      },
    );

    // Act
    final unused = await _unusedOf(app);

    // Assert
    expect(unused, contains('Theme.spacing.small'));
    expect(unused, isNot(contains('Theme.spacing.medium')));
  });

  test('a read is the element of the getter, not a name that looks alike', () async {
    // Arrange
    final app = _app(
      screens: <String, String>{
        'src/features/home/home_view.dart': _screen(
          <String>['Theme.radii.small', 'const Grid().spacing.massive'],
          imports:
              '\nfinal class Steps {\n  const Steps();\n  double get massive => 1;\n}\n\n'
              'final class Grid {\n  const Grid();\n  Steps get spacing => const Steps();\n}\n',
        ),
      },
    );

    // Act
    final unused = await _unusedOf(app);

    // Assert
    expect(unused, contains('Theme.spacing.massive'));
    expect(unused, isNot(contains('Theme.radii.small')));
  });

  test('a part read whole reads all its values, a comment reads none', () async {
    // Arrange
    final app = _app(
      screens: <String, String>{
        'src/features/home/home_view.dart':
            '${_screen(<String>['final Object radii = Theme.radii'])}\n/// Not [Theme.durations.fast].\nvoid other() {}\n',
      },
    );

    // Act
    final unused = await _unusedOf(app);

    // Assert
    expect(unused, isNot(contains('Theme.radii.small')));
    expect(unused, contains('Theme.durations.fast'));
  });

  test('a group none of whose colors is read is unused whole, and removed with its class', () async {
    // Arrange
    final app = _app();
    final colors = File(p.join(app.path, 'lib/src/common/theme/colors.dart'));

    // Act
    final unused = await UnusedThemeValues.find(package: app.path);
    UnusedThemeValues.remove(<UnusedThemeValue>[
      for (final value in unused)
        if (value.read == 'Theme.colors.feedback') value,
    ]);

    // Assert
    expect(colors.readAsStringSync(), isNot(contains('Feedback')));
  });

  test('the removal of a value takes the comment at the end of its line', () async {
    // Arrange
    final app = _app(
      theme: <String, String>{
        ...themeFiles,
        'radii.dart': (themeFiles['radii.dart'] ?? '').replaceFirst(
          'double get small => 4;',
          'double get small => 4; // the smallest',
        ),
      },
    );
    final radii = File(p.join(app.path, 'lib/src/common/theme/radii.dart'));

    // Act
    final unused = await UnusedThemeValues.find(package: app.path);
    UnusedThemeValues.remove(<UnusedThemeValue>[
      for (final value in unused)
        if (value.read == 'Theme.radii.small') value,
    ]);

    // Assert
    expect(radii.readAsStringSync(), isNot(contains('smallest')));
  });

  test('a group of sizes read by no file is unused whole, a width of border by itself', () async {
    // Arrange
    final app = _app(
      screens: <String, String>{
        'src/features/home/home_view.dart': _screen(<String>['Theme.sizes.icon.small', 'Theme.borders.thin']),
      },
    );

    // Act
    final unused = await _unusedOf(app);

    // Assert
    expect(unused, contains('Theme.sizes.control'));
    expect(unused, contains('Theme.borders.thick'));
    expect(unused, isNot(contains('Theme.sizes.icon')));
    expect(unused, isNot(contains('Theme.borders.thin')));
  });

  test('a size of its own of the sizes is unused when no file reads it', () async {
    // Arrange
    final theme = <String, String>{
      ...themeFiles,
      'sizes.dart': (themeFiles['sizes.dart'] ?? '').replaceFirst(
        'ControlSizes get control => const ControlSizes();',
        'ControlSizes get control => const ControlSizes();\n\n  double get content => 720;\n\n  double get gutter => 24;',
      ),
    };
    final app = _app(
      theme: theme,
      screens: <String, String>{
        'src/features/home/home_view.dart': _screen(<String>['Theme.sizes.content']),
      },
    );

    // Act
    final unused = await _unusedOf(app);

    // Assert
    expect(unused, contains('Theme.sizes.gutter'));
    expect(unused, isNot(contains('Theme.sizes.content')));
  });
}
