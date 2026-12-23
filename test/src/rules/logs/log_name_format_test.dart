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

import 'package:fiber_app_lints/src/fixes/naming/write_name_in_snake_case.dart';
import 'package:fiber_app_lints/src/rules/logs/log_name_format.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(LogNameFormatTest);
  });
}

@reflectiveTest
final class LogNameFormatTest extends AppRuleTest {
  static const String _file = 'src/features/tasks/task_list/task_list_provider.dart';

  static String _groupOf(String annotation) =>
      "import 'package:fiber_app/mobile.dart';\n"
      '\n'
      '$annotation\n'
      'abstract final class TaskListLogs {\n'
      "  @InfoLog('Shown.')\n"
      '  void shown();\n'
      '}\n';

  @override
  void setUp() {
    rule = LogNameFormat();
    super.setUp();
  }

  Future<void> test_snakeCase() async {
    // Assert
    await assertInFile(file: _file, code: _groupOf("@Log(tag: 'task_list', name: 'task_lists')"));
  }

  Future<void> test_tagInCamelCase() async {
    // Assert
    await assertInFile(file: _file, code: _groupOf("@Log(tag: 'taskList')"), at: <String>["'taskList'"]);
  }

  Future<void> test_nameInKebabCase() async {
    // Assert
    await assertInFile(
      file: _file,
      code: _groupOf("@Log(tag: 'task_list', name: 'task-lists')"),
      at: <String>["'task-lists'"],
    );
  }

  Future<void> test_messageNamesTheTag() async {
    // Arrange
    final unit = await resolveFile(newFile('$testPackageLibPath/$_file', _groupOf("@Log(tag: 'taskList')")).path);

    // Act
    final diagnostic = unit.diagnostics.singleWhere((each) => each.diagnosticCode == LogNameFormat.code);

    // Assert
    expect(diagnostic.message, startsWith("The log tag 'taskList' is not in snake_case starting with a letter"));
    expect(diagnostic.correctionMessage, "Write it in snake_case, starting with a letter, such as 'task_list'.");
  }

  Future<void> test_fixWritesTheSnakeCase() async {
    // Arrange
    final path = newFile('$testPackageLibPath/$_file', _groupOf("@Log(tag: 'taskList')")).path;
    final unit = await resolveFile(path);

    // Act
    final files = await EditorFix(unit).apply(factory: WriteNameInSnakeCase.new, provider: resourceProvider);

    // Assert
    expect(files[path], _groupOf("@Log(tag: 'task_list')"));
  }
}
