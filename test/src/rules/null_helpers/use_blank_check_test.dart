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

import 'package:fiber_app_lints/src/rules/null_helpers/use_blank_check.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/null_helpers/null_helper_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UseBlankCheckTest);
  });
}

@reflectiveTest
final class UseBlankCheckTest extends NullHelperRuleTest {
  @override
  void setUp() {
    rule = UseBlankCheck();
    super.setUp();
  }

  Future<void> test_trimmedText() async {
    // Arrange
    final code = source('bool isEmptyTitle(Task task) => task.title.trim().isEmpty;\n');
    await expectOne(code: code, snippet: 'task.title.trim().isEmpty');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('bool isEmptyTitle(Task task) => task.title.isBlank;\n'));
  }

  Future<void> test_trimmedNotEmpty() async {
    // Arrange
    final code = source('bool hasTitle(String title) => title.trim().isNotEmpty;\n');
    await expectOne(code: code, snippet: 'title.trim().isNotEmpty');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('bool hasTitle(String title) => title.isNotBlank;\n'));
  }

  Future<void> test_nullOrBlank() async {
    // Arrange
    final code = source('bool isMissing(String? note) => note == null || note.trim().isEmpty;\n');
    await expectOne(code: code, snippet: 'note == null || note.trim().isEmpty');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('bool isMissing(String? note) => note.isNullOrBlank;\n'));
  }

  Future<void> test_notNullAndNotBlank() async {
    // Arrange
    final code = source('bool hasNote(String? note) => note != null && note.trim().isNotEmpty;\n');
    await expectOne(code: code, snippet: 'note != null && note.trim().isNotEmpty');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('bool hasNote(String? note) => note.isNotNullOrBlank;\n'));
  }

  Future<void> test_nullAwareTrim() async {
    // Arrange
    final code = source('bool isMissing(Task task) => task.note?.trim().isEmpty ?? true;\n');
    await expectOne(code: code, snippet: 'task.note?.trim().isEmpty ?? true');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('bool isMissing(Task task) => task.note.isNullOrBlank;\n'));
  }

  Future<void> test_promotedAfter() async {
    await assertNoDiagnostics(
      source('''
int lengthOf(String? note) {
  if (note == null || note.trim().isEmpty) return 0;
  return note.length;
}
'''),
    );
  }
}
