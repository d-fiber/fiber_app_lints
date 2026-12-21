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

import 'package:fiber_app_lints/src/rules/null_helpers/use_null_or_empty_check.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/null_helpers/null_helper_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UseNullOrEmptyCheckTest);
  });
}

@reflectiveTest
final class UseNullOrEmptyCheckTest extends NullHelperRuleTest {
  @override
  void setUp() {
    rule = UseNullOrEmptyCheck();
    super.setUp();
  }

  Future<void> test_nullOrEmpty() async {
    // Arrange
    final code = source('bool isMissing(String? note) => note == null || note.isEmpty;\n');
    await expectOne(code: code, snippet: 'note == null || note.isEmpty');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('bool isMissing(String? note) => note.isNullOrEmpty;\n'));
  }

  Future<void> test_notNullAndNotEmpty_ofAList() async {
    // Arrange
    final code = source('bool hasTags(Task task) => task.tags != null && task.tags!.isNotEmpty;\n');
    await expectOne(code: code, snippet: 'task.tags != null && task.tags!.isNotEmpty');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('bool hasTags(Task task) => task.tags.isNotNullOrEmpty;\n'));
  }

  Future<void> test_nullFirst() async {
    // Arrange
    final code = source('bool isMissing(String? note) => null == note || note.isEmpty;\n');

    // Assert
    await expectOne(code: code, snippet: 'null == note || note.isEmpty');
  }

  Future<void> test_inALongerCheck() async {
    // Arrange
    final code = source('bool isMissing(String? note, bool isOld) => isOld || note == null || note.isEmpty;\n');
    await expectOne(code: code, snippet: 'note == null || note.isEmpty');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('bool isMissing(String? note, bool isOld) => isOld || note.isNullOrEmpty;\n'));
  }

  Future<void> test_nullAwareCheck() async {
    // Arrange
    final code = source('bool isMissing(Task task) => task.note?.isEmpty ?? true;\n');
    await expectOne(code: code, snippet: 'task.note?.isEmpty ?? true');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('bool isMissing(Task task) => task.note.isNullOrEmpty;\n'));
  }

  Future<void> test_nullAwareNotEmpty() async {
    // Arrange
    final code = source('bool hasNote(Task task) => task.note?.isNotEmpty ?? false;\n');

    // Assert
    await expectOne(code: code, snippet: 'task.note?.isNotEmpty ?? false');
  }

  Future<void> test_promotedAfter() async {
    await assertNoDiagnostics(
      source('''
int lengthOf(String? note) {
  if (note == null || note.isEmpty) return 0;
  return note.length;
}
'''),
    );
  }

  Future<void> test_promotedInTheSameCheck() async {
    await assertNoDiagnostics(
      source('bool isShort(String? note) => note == null || note.isEmpty || note.length < 3;\n'),
    );
  }

  Future<void> test_notAdjacent() async {
    await assertNoDiagnostics(
      source('bool isMissing(String? note, bool isOld) => note == null || isOld || note.isEmpty;\n'),
    );
  }

  Future<void> test_otherValue() async {
    await assertNoDiagnostics(source('bool isMissing(String? note, String other) => note == null || other.isEmpty;\n'));
  }

  Future<void> test_call() async {
    await assertNoDiagnostics(
      source('String? read() => null;\nbool isMissing() => read() == null || read()!.isEmpty;\n'),
    );
  }
}
