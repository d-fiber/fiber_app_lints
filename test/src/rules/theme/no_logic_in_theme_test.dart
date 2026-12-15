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

import 'package:fiber_app_lints/src/rules/theme/no_logic_in_theme.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoLogicInThemeTest);
  });
}

/// `radii.dart` with [member] added, after [imports].
String _radiiWith({required String member, String imports = ''}) => (themeFiles['radii.dart'] ?? '')
    .replaceFirst('const Radii();', 'const Radii();\n\n  $member')
    .replaceFirst(
      "import 'package:fiber_app/theme/mobile.dart';",
      "${imports}import 'package:fiber_app/theme/mobile.dart';",
    );

@reflectiveTest
final class NoLogicInThemeTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = NoLogicInTheme();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_aCondition() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radiiWith(member: 'double get card => small > 2 ? small : medium;'),
    at: <String>['small > 2 ^?^ small'],
  );

  Future<void> test_aChangeOfModeChosenByACondition() => assertInFile(
    file: themeFile('transitions.dart'),
    code: (themeFiles['transitions.dart'] ?? '').replaceFirst(
      '=> const ThemeChangeAnimation.circle(duration: Duration(milliseconds: 300));',
      '=>\n      2 > 1\n'
          '          ? const ThemeChangeAnimation.fade(duration: Duration(milliseconds: 300))\n'
          '          : const ThemeChangeAnimation.circle(duration: Duration(milliseconds: 300));',
    ),
    at: <String>['2 > 1\n          ^?^ const'],
  );

  Future<void> test_aSwitch() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radiiWith(member: 'double get card => switch (small) { 4 => medium, _ => small };'),
    at: <String>['=> ^switch^ ('],
  );

  Future<void> test_aLoopInABlock() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radiiWith(
      member:
          'double get card {\n    var total = 0.0;\n    for (var step = 0; step < 2; step++) {\n'
          '      total += small;\n    }\n    if (total > 4) return total;\n    return medium;\n  }',
    ),
    at: <String>['^for^ (', '^if^ (total'],
  );

  Future<void> test_aReadOfTheServices() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radiiWith(
      member: 'double get card => Services.tasks.hashCode.toDouble();',
      imports: "import 'package:services/gen/services.g.dart';\n",
    ),
    at: <String>['=> ^Services^.'],
  );

  Future<void> test_aValueDerivedFromAnother() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radiiWith(member: 'double get card => medium * 1.5;'),
  );

  Future<void> test_choicesOfNullAndOfBooleans() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radiiWith(
      member:
          'double get a => _maybe ?? 4;\n\n  bool get b => _flag && small > 2;\n\n  int? get c => _text?.length;\n\n'
          '  static const double? _maybe = null;\n\n  static const bool _flag = true;\n\n  static const String? _text = null;',
    ),
    at: <String>['_maybe ^??^ 4', '_flag ^&&^ small', '_text^?.^length'],
  );

  Future<void> test_theTimeAndChance() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radiiWith(
      member: 'double get a => math.Random().nextDouble();\n\n  double get b => DateTime.now().hashCode.toDouble();',
      imports: "import 'dart:math' as math;\n",
    ),
    at: <String>['=> ^math.Random^()', '=> ^DateTime.now^()'],
  );

  Future<void> test_aHelperOfTheAppOutsideTheTheme() {
    // Arrange
    newFile(
      '$testPackageLibPath/src/common/extensions/theme_helper.dart',
      'double adaptive(double apple, double other) => other;\n\nconst double gutter = 8;\n',
    );

    // Assert
    return assertInFile(
      file: themeFile('radii.dart'),
      code: _radiiWith(
        member: 'double get a => adaptive(10, 12);\n\n  double get b => gutter;',
        imports: "import '../extensions/theme_helper.dart';\n",
      ),
      at: <String>['=> ^adaptive^(', '=> ^gutter^;'],
    );
  }

  Future<void> test_aReferenceInADocComment() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radiiWith(member: '/// Never reads [Services].\n  double get a => 4;'),
  );

  Future<void> test_everyOtherChoiceAndLoop() => assertInFile(
    file: themeFile('radii.dart'),
    code: _radiiWith(
      member:
          'List<double> get a => [if (small > 2) small, for (final step in [1.0]) step];\n\n'
          '  double get b {\n    switch (small) {\n      case 4:\n        return medium;\n      default:\n'
          '        return small;\n    }\n  }\n\n'
          '  double get c {\n    double? value;\n    value ??= small;\n    var count = 0;\n    while (count < 4) {\n'
          '      count += 1;\n    }\n    do {\n      count -= 1;\n    } while (count > 8);\n    return value;\n  }\n\n'
          '  int? get d => _text?.toString().length;\n\n'
          '  Future<double> get e async => await Future<double>.value(small);\n\n'
          '  String? get f => _text?..toString();\n\n'
          '  static const String? _text = null;',
    ),
    at: <String>[
      '[^if^ (small',
      '^for^ (final step',
      '^switch^ (small) {',
      'value ^??=^ small',
      '^while^ (count < 4)',
      '^do^ {',
      '_text^?.^toString().length',
      '=> ^await^ Future',
      '_text^?..^toString()',
    ],
  );
}
