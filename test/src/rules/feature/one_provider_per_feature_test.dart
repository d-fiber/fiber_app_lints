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

import 'package:fiber_app_lints/src/rules/feature/one_provider_per_feature.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(OneProviderPerFeatureTest);
  });
}

@reflectiveTest
final class OneProviderPerFeatureTest extends AppRuleTest {
  @override
  void setUp() {
    rule = OneProviderPerFeature();
    super.setUp();
  }

  String _provider(String name) =>
      "import 'package:fiber_app/fiber_app.dart';\n\n"
      'final class ${name}State {}\n\n'
      'final class ${name}Provider extends ProviderNotifier<${name}State> {\n'
      '  ${name}Provider() : super(${name}State());\n'
      '}\n';

  Future<void> test_twoProvidersInOneFolder() {
    // Arrange
    newFile(
      '$testPackageLibPath/tasks/tasks_provider.dart',
      _provider('Tasks'),
    );

    // Assert
    return assertInFile(
      file: 'tasks/add_task_provider.dart',
      code: _provider('AddTask'),
      at: <String>['final class ^AddTaskProvider'],
    );
  }

  Future<void> test_oneProviderPerFolder() {
    // Arrange
    newFile(
      '$testPackageLibPath/tasks/tasks/tasks_provider.dart',
      _provider('Tasks'),
    );

    // Assert
    return assertInFile(
      file: 'tasks/add_task/add_task_provider.dart',
      code: _provider('AddTask'),
    );
  }

  Future<void> test_twoProvidersInOneFile() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code:
        '${_provider('Tasks')}\n${_provider('Filter').split('\n\n').skip(1).join('\n\n')}',
    at: <String>['final class ^TasksProvider', 'final class ^FilterProvider'],
  );

  Future<void> test_aPartOfTheProvider() {
    newFile(
      '$testPackageLibPath/tasks/tasks_state_provider.dart',
      "part of 'tasks_provider.dart';\n",
    );
    return assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: _provider('Tasks').replaceFirst(
        "import 'package:fiber_app/fiber_app.dart';\n",
        "import 'package:fiber_app/fiber_app.dart';\n\n"
            "part 'tasks_state_provider.dart';\n",
      ),
    );
  }
}
