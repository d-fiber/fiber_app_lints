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

import 'package:fiber_app_lints/src/analysis/project/app_only_rule.dart';
import 'package:fiber_app_lints/src/rules/strings/no_hardcoded_text.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AppOnlyRuleTest);
  });
}

@reflectiveTest
final class AppOnlyRuleTest extends AppRuleTest {
  static const String _code = "const title = Text('Tasks');";

  @override
  void setUp() {
    rule = AppOnlyRule(NoHardcodedText());
    super.setUp();
  }

  Future<void> test_anAppIsChecked() async {
    // Arrange
    final code = source(_code);

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: "'Tasks'")]);
  }

  Future<void> test_aPackageWithoutFiberAppIsNot() async {
    // Arrange
    dependOnFiberApp(false);
    final code = source(_code);

    // Assert
    await assertNoDiagnostics(code);
  }

  void test_theRuleKeepsItsName() {
    // Assert
    expect(rule.name, 'no_hardcoded_text');
    expect((rule as AppOnlyRule).diagnosticCode, NoHardcodedText.code);
  }
}
