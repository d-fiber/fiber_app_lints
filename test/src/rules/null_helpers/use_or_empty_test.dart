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

import 'package:fiber_app_lints/src/rules/null_helpers/use_or_empty.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/null_helpers/null_helper_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UseOrEmptyTest);
  });
}

@reflectiveTest
final class UseOrEmptyTest extends NullHelperRuleTest {
  @override
  void setUp() {
    rule = UseOrEmpty();
    super.setUp();
  }

  Future<void> test_text() async {
    // Arrange
    final code = source("String titleOf(String? title) => title ?? '';\n");
    await expectOne(code: code, snippet: "title ?? ''");

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('String titleOf(String? title) => title.orEmpty;\n'));
  }

  Future<void> test_nullAwareChain_isWrapped() async {
    // Arrange
    final code = source("String titleOf(Task? task) => task?.title ?? '';\n");
    await expectOne(code: code, snippet: "task?.title ?? ''");

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('String titleOf(Task? task) => (task?.title).orEmpty;\n'));
  }

  Future<void> test_property() async {
    // Arrange
    final code = source("String noteOf(Task task) => task.note ?? '';\n");
    await expectOne(code: code, snippet: "task.note ?? ''");

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('String noteOf(Task task) => task.note.orEmpty;\n'));
  }

  Future<void> test_await_isWrapped() async {
    // Arrange
    final code = source("Future<String> load(Future<String?> note) async => await note ?? '';\n");
    await expectOne(code: code, snippet: "await note ?? ''");

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('Future<String> load(Future<String?> note) async => (await note).orEmpty;\n'));
  }

  Future<void> test_constList() async {
    // Arrange
    final code = source('List<String> tagsOf(Task task) => task.tags ?? const [];\n');
    await expectOne(code: code, snippet: 'task.tags ?? const []');

    // Act
    final fixed = await applyFix();

    // Assert
    expect(fixed, source('List<String> tagsOf(Task task) => task.tags.orEmpty;\n'));
  }

  Future<void> test_otherFallback() async {
    await assertNoDiagnostics(source("String titleOf(String? title) => title ?? 'Untitled';\n"));
  }

  Future<void> test_growableList() async {
    await assertNoDiagnostics(source('List<String> tagsOf(Task task) => task.tags ?? [];\n'));
  }

  Future<void> test_chainOfFallbacks() async {
    await assertNoDiagnostics(source("String nameOf(String? a, String? b) => a ?? b ?? '';\n"));
  }

  Future<void> test_object() async {
    await assertNoDiagnostics(source("Object nameOf(Object? name) => name ?? '';\n"));
  }

  Future<void> test_constant() async {
    await assertNoDiagnostics(source("const String? _name = null;\nconst String name = _name ?? '';\n"));
  }

  Future<void> test_withoutTheHelpers() async {
    await assertNoDiagnostics("String titleOf(String? title) => title ?? '';\n");
  }

  Future<void> test_otherPackage() async {
    await assertNoDiagnostics(
      "import 'package:other/other.dart';\n\nString fallbackOf(String? text) => text.orIfBlank('-');\n"
      "String titleOf(String? title) => title ?? '';\n",
    );
  }
}
