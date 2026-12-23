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

import 'package:fiber_app_lints/src/rules/analytics/analytika_id_name_format.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AnalytikaIdNameFormatTest);
  });
}

@reflectiveTest
final class AnalytikaIdNameFormatTest extends AppRuleTest {
  static const String _file = 'src/features/tasks/task_list/task_list_provider.dart';

  static String _idOf(String name) =>
      "import 'package:fiber_analytika/fiber_analytika.dart';\n"
      '\n'
      "const AnalytikaId saveTask = AnalytikaId('$name');\n";

  @override
  void setUp() {
    rule = AnalytikaIdNameFormat();
    super.setUp();
  }

  Future<void> test_snakeCase() async {
    // Assert
    await assertInFile(file: _file, code: _idOf('save_task'));
  }

  Future<void> test_camelCase() async {
    // Assert
    await assertInFile(file: _file, code: _idOf('saveTask'), at: <String>["'saveTask'"]);
  }

  Future<void> test_anotherTypeIsLeftAlone() async {
    // Assert
    await assertInFile(
      file: _file,
      code:
          "extension type const AnalytikaId(String name) {}\n\nconst AnalytikaId saveTask = AnalytikaId('saveTask');\n",
    );
  }

  Future<void> test_messageSaysTheSeriesRestarts() async {
    // Arrange
    final unit = await resolveFile(newFile('$testPackageLibPath/$_file', _idOf('saveTask')).path);

    // Act
    final diagnostic = unit.diagnostics.singleWhere((each) => each.diagnosticCode == AnalytikaIdNameFormat.code);

    // Assert
    expect(
      diagnostic.message,
      "The analytics id 'saveTask' is not in snake_case starting with a letter: an id is "
      'named in lowercase letters, digits and underscores.',
    );
    expect(
      diagnostic.correctionMessage,
      "Name it in snake_case, such as 'save_task'. The analytics already recorded stay under 'saveTask', and a new "
      'series starts under the new id.',
    );
  }
}
