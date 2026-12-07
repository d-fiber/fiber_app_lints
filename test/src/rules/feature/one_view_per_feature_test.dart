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

import 'package:fiber_app_lints/src/rules/feature/one_view_per_feature.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(OneViewPerFeatureTest);
  });
}

@reflectiveTest
final class OneViewPerFeatureTest extends AppRuleTest {
  @override
  void setUp() {
    rule = OneViewPerFeature();
    super.setUp();
  }

  String _view(String name) => source('''
final class $name extends StatelessWidget {
  const $name();
}
''');

  Future<void> test_twoViewsInOneFolder() {
    // Arrange
    newFile('$testPackageLibPath/tasks/tasks_view.dart', _view('TasksView'));

    // Assert
    return assertInFile(
      file: 'tasks/add_task_view.dart',
      code: _view('AddTaskView'),
      at: <String>['final class ^AddTaskView'],
    );
  }

  Future<void> test_oneViewPerFolder() {
    // Arrange
    newFile(
      '$testPackageLibPath/tasks/tasks/tasks_view.dart',
      _view('TasksView'),
    );

    // Assert
    return assertInFile(
      file: 'tasks/add_task/add_task_view.dart',
      code: _view('AddTaskView'),
    );
  }

  Future<void> test_aViewWithItsProviderAndWidgets() {
    // Arrange
    newFile(
      '$testPackageLibPath/settings/settings_provider.dart',
      'final class SettingsProvider {}\n',
    );
    newFile(
      '$testPackageLibPath/settings/widgets/sync_result_tile.dart',
      _view('SyncResultTile'),
    );

    // Assert
    return assertInFile(
      file: 'settings/settings_view.dart',
      code: _view('SettingsView'),
    );
  }

  Future<void> test_theViewAfterAnotherClass() {
    // Arrange
    newFile('$testPackageLibPath/tasks/tasks_view.dart', _view('TasksView'));

    // Assert
    return assertInFile(
      file: 'tasks/add_task_view.dart',
      code: source('''
final class _Field extends StatelessWidget {
  const _Field();
}

final class AddTaskView extends StatelessWidget {
  const AddTaskView();
}
'''),
      at: <String>['final class ^AddTaskView'],
    );
  }
}
