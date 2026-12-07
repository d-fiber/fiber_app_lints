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

import 'package:fiber_app_lints/src/rules/provider/state_types_in_provider_file.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(StateTypesInProviderFileTest);
  });
}

@reflectiveTest
final class StateTypesInProviderFileTest extends AppRuleTest {
  @override
  void setUp() {
    rule = StateTypesInProviderFile();
    super.setUp();
  }

  Future<void> test_enumInItsOwnFile() {
    newFile(
      '$testPackageLibPath/add_task_error.dart',
      'enum AddTaskError { emptyTitle }\n',
    );
    return assertInFile(
      file: 'add_task_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

import 'add_task_error.dart';

final class AddTaskState {
  AddTaskError? error;
}

final class AddTaskProvider extends ProviderNotifier<AddTaskState> {
  AddTaskProvider() : super(AddTaskState());
}
''',
      at: <String>['^AddTaskError?^ error'],
    );
  }

  Future<void> test_classInATypeArgument() {
    newFile(
      '$testPackageLibPath/tasks_filter.dart',
      'final class TasksFilter {}\n',
    );
    return assertInFile(
      file: 'tasks_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

import 'tasks_filter.dart';

final class TasksState {
  List<TasksFilter> filters = <TasksFilter>[];
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''',
      at: <String>['^List<TasksFilter>^ filters'],
    );
  }

  Future<void> test_enumBelowTheState() => assertInFile(
    file: 'add_task_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class AddTaskState {
  AddTaskError? error;
}

enum AddTaskError { emptyTitle }

final class AddTaskProvider extends ProviderNotifier<AddTaskState> {
  AddTaskProvider() : super(AddTaskState());
}
''',
    at: <String>['^AddTaskError?^ error'],
  );

  Future<void> test_enumAboveTheState() => assertInFile(
    file: 'add_task_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

enum AddTaskError { emptyTitle }

final class AddTaskState {
  AddTaskError? error;
  String title = '';
}

final class AddTaskProvider extends ProviderNotifier<AddTaskState> {
  AddTaskProvider() : super(AddTaskState());
}
''',
  );

  Future<void> test_typeOfAnotherProviderFile() {
    newFile(
      '$testPackageLibPath/tasks_provider.dart',
      'enum TasksSort { name }\n',
    );
    return assertInFile(
      file: 'settings_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

import 'tasks_provider.dart';

final class SettingsState {
  TasksSort sort = TasksSort.name;
}

final class SettingsProvider extends ProviderNotifier<SettingsState> {
  SettingsProvider() : super(SettingsState());
}
''',
    );
  }

  Future<void> test_generatedType() {
    newFile(
      '$testPackageLibPath/gen/strings.g.dart',
      'enum Language { en, fr }\n',
    );
    return assertInFile(
      file: 'settings_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

import 'gen/strings.g.dart';

final class SettingsState {
  Language language = Language.en;
}

final class SettingsProvider extends ProviderNotifier<SettingsState> {
  SettingsProvider() : super(SettingsState());
}
''',
    );
  }

  Future<void> test_severalVariablesOfOneType() {
    newFile(
      '$testPackageLibPath/tasks_filter.dart',
      'final class TasksFilter {}\n',
    );
    return assertInFile(
      file: 'tasks_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

import 'tasks_filter.dart';

final class TasksState {
  TasksFilter? first, second;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''',
      at: <String>['^TasksFilter?^ first'],
    );
  }

  Future<void> test_typeInARecordOrAFunction() {
    newFile(
      '$testPackageLibPath/tasks_filter.dart',
      'final class TasksFilter {}\nenum TasksSort { name }\n',
    );
    return assertInFile(
      file: 'tasks_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

import 'tasks_filter.dart';

final class TasksState {
  (TasksFilter, int)? pair;
  void Function(TasksSort sort)? onSort;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''',
      at: <String>[
        '^(TasksFilter, int)?^ pair',
        '^void Function(TasksSort sort)?^ onSort',
      ],
    );
  }
}
