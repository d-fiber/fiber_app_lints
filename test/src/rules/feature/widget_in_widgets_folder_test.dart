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

import 'package:fiber_app_lints/src/rules/feature/widget_in_widgets_folder.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(WidgetInWidgetsFolderTest);
  });
}

@reflectiveTest
final class WidgetInWidgetsFolderTest extends AppRuleTest {
  static const String _features = 'src/features';

  @override
  void setUp() {
    rule = WidgetInWidgetsFolder();
    super.setUp();
  }

  String _widget(String name) => source('''
final class $name extends StatelessWidget {
  const $name();
}
''');

  Future<void> test_aWidgetAtTheRootOfAFeature() async {
    // Arrange
    final code = _widget('TaskTile');
    final file = newFile('$testPackageLibPath/$_features/tasks/task_tile.dart', code);

    // Assert
    await assertDiagnosticsInFile(file.path, [
      lint(
        code.indexOf('TaskTile'),
        'TaskTile'.length,
        correctionContains: 'lib/src/features/tasks/widgets/task_tile.dart',
      ),
    ]);
  }

  Future<void> test_aWidgetOutOfAFolderOfFeatures() async {
    // Arrange
    final code = _widget('TaskTile');
    final file = newFile('$testPackageLibPath/$_features/task_tile.dart', code);

    // Assert
    await assertDiagnosticsInFile(file.path, [
      lint(
        code.indexOf('TaskTile'),
        'TaskTile'.length,
        correctionContains: 'lib/src/features/<feature>/widgets/task_tile.dart',
      ),
    ]);
  }

  Future<void> test_aWidgetInTheWidgetsFolder() =>
      assertInFile(file: '$_features/tasks/widgets/task_tile.dart', code: _widget('TaskTile'));

  Future<void> test_theView() => assertInFile(file: '$_features/tasks/tasks_view.dart', code: _widget('TasksView'));

  Future<void> test_theShellOfTheApp() => assertInFile(file: 'main.dart', code: _widget('App'));

  Future<void> test_aWidgetSharedInCommon() =>
      assertInFile(file: 'src/common/money_text.dart', code: _widget('MoneyText'));

  Future<void> test_aWidgetInCommonWidgets() =>
      assertInFile(file: 'src/common/widgets/choice_control.dart', code: _widget('ChoiceControl'));

  Future<void> test_aWidgetOutOfTheLayout() => assertInFile(file: 'tasks/task_tile.dart', code: _widget('TaskTile'));

  Future<void> test_notAWidget() =>
      assertInFile(file: '$_features/tasks/task_filter.dart', code: 'final class TaskFilter {}\n');
}
