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
}
