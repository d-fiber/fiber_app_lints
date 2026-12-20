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

import 'package:fiber_app_lints/src/rules/null_helpers/use_or_zero.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/null_helpers/null_helper_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UseOrZeroTest);
  });
}

@reflectiveTest
final class UseOrZeroTest extends NullHelperRuleTest {
  @override
  void setUp() {
    rule = UseOrZero();
    super.setUp();
  }

  Future<void> test_int() async {
    // Arrange
    final code = source('int countOf(Task task) => task.count ?? 0;\n');
    await expectOne(code: code, snippet: 'task.count ?? 0');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('int countOf(Task task) => task.count.orZero;\n'));
  }

  Future<void> test_double() async {
    // Arrange
    final code = source('double ratioOf(Task? task) => task?.ratio ?? 0.0;\n');
    await expectOne(code: code, snippet: 'task?.ratio ?? 0.0');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('double ratioOf(Task? task) => (task?.ratio).orZero;\n'));
  }

  Future<void> test_doubleWithAWholeZero() async {
    // Arrange
    final code = source('double ratioOf(Task task) => task.ratio ?? 0;\n');

    // Assert
    await expectOne(code: code, snippet: 'task.ratio ?? 0');
  }

  Future<void> test_otherFallback() async {
    await assertNoDiagnostics(source('int countOf(Task task) => task.count ?? 1;\n'));
  }

  Future<void> test_num() async {
    await assertNoDiagnostics(source('num countOf(num? count) => count ?? 0;\n'));
  }
}
