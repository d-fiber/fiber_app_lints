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

import 'package:fiber_app_lints/src/rules/provider/state_in_provider_file.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(StateInProviderFileTest);
  });
}

@reflectiveTest
final class StateInProviderFileTest extends AppRuleTest {
  @override
  void setUp() {
    rule = StateInProviderFile();
    super.setUp();
  }

  Future<void> test_stateInAnotherFile() {
    newFile(
      '$testPackageLibPath/tasks_state.dart',
      'final class TasksState {\n  int count = 0;\n}\n',
    );
    return assertInFile(
      file: 'tasks_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

import 'tasks_state.dart';

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''',
      at: <String>['<^TasksState'],
    );
  }

  Future<void> test_stateInTheFile() => assertInFile(
    file: 'tasks_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class TasksState {
  int count = 0;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''',
  );

  Future<void> test_stateOfTheSdk() => assertInFile(
    file: 'count_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class CountProvider extends ProviderNotifier<Duration> {
  CountProvider() : super(Duration.zero);
}
''',
  );

  Future<void> test_stateOfAnotherPackage() => assertInFile(
    file: 'price_provider.dart',
    code: '''
import 'package:fiber_money/money.dart';
import 'package:fiber_app/fiber_app.dart';

final class PriceProvider extends ProviderNotifier<Money> {
  PriceProvider() : super(const Money(0));
}
''',
  );

  Future<void> test_stateOfABaseProvider() {
    newFile(
      '$testPackageLibPath/tasks_state.dart',
      'final class TasksState {\n  int count = 0;\n}\n',
    );
    return assertInFile(
      file: 'tasks_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

import 'tasks_state.dart';

abstract class ListProvider<S> extends ProviderNotifier<S> {
  ListProvider(super.state);
}

final class TasksProvider extends ListProvider<TasksState> {
  TasksProvider() : super(TasksState());
}
''',
      at: <String>['ListProvider<^TasksState^>'],
    );
  }
}
