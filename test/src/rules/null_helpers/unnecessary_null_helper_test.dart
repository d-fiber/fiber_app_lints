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

import 'package:fiber_app_lints/src/rules/null_helpers/unnecessary_null_helper.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/null_helpers/null_helper_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnnecessaryNullHelperTest);
  });
}

@reflectiveTest
final class UnnecessaryNullHelperTest extends NullHelperRuleTest {
  @override
  void setUp() {
    rule = UnnecessaryNullHelper();
    super.setUp();
  }

  Future<void> test_orEmptyOnAText() async {
    // Arrange
    final code = source('String titleOf(Task task) => task.title.orEmpty;\n');
    await expectOne(code: code, snippet: 'task.title.orEmpty');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('String titleOf(Task task) => task.title;\n'));
  }

  Future<void> test_nullOrBlankOnAText() async {
    // Arrange
    final code = source('bool isEmptyTitle(Task task) => task.title.isNullOrBlank;\n');
    await expectOne(code: code, snippet: 'task.title.isNullOrBlank');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('bool isEmptyTitle(Task task) => task.title.isBlank;\n'));
  }

  Future<void> test_identifier() async {
    // Arrange
    final code = source('bool isEmptyTitle(String title) => title.isNullOrEmpty;\n');
    await expectOne(code: code, snippet: 'title.isNullOrEmpty');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('bool isEmptyTitle(String title) => title.isEmpty;\n'));
  }

  Future<void> test_mayBeNull() async {
    await assertNoDiagnostics(source('String noteOf(Task task) => task.note.orEmpty;\n'));
  }

  Future<void> test_meaningfulOnAText() async {
    await assertNoDiagnostics(source("String nameOf(Task task) => task.title.orIfBlank('-');\n"));
  }

  Future<void> test_afterNullAware() async {
    await assertNoDiagnostics(source('String? titleOf(Task? task) => task?.title.orEmpty;\n'));
  }
}
