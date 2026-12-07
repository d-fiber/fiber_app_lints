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

import 'package:fiber_app_lints/src/rules/provider/provider_parameter_name.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ProviderParameterNameTest);
  });
}

@reflectiveTest
final class ProviderParameterNameTest extends AppRuleTest {
  @override
  void setUp() {
    newFile('$testPackageLibPath/tasks/tasks_provider.dart', '''
import 'package:fiber_app/fiber_app.dart';

final class TasksState {
  int count = 0;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''');
    rule = ProviderParameterName();
    super.setUp();
  }

  Future<void> test_closureNamedVm() {
    const code = '''
import 'tasks_provider.dart';

int Function(TasksProvider) read = (vm) => vm.state.count;
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['(^vm^)'],
    );
  }

  Future<void> test_builderOfProvider() {
    const code = '''
import 'tasks_provider.dart';

void provide(int Function(Object context, TasksProvider provider, Object? child) b) {}

void build() => provide((context, vm, child) => vm.state.count);
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['(context, ^vm^, child)'],
    );
  }

  Future<void> test_methodParameter() {
    const code = '''
import 'tasks_provider.dart';

int count({required TasksProvider tasks}) => tasks.state.count;
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['TasksProvider ^tasks^}'],
    );
  }

  Future<void> test_namedProvider() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
import 'tasks_provider.dart';

int Function(TasksProvider) read = (provider) => provider.state.count;
''',
  );

  Future<void> test_unused() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
import 'tasks_provider.dart';

int Function(TasksProvider) read = (_) => 0;
''',
  );

  Future<void> test_otherTypes() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
int twice(int vm) => vm * 2;
''',
  );

  Future<void> test_typeParameterOfAProvider() {
    const code = '''
import 'tasks_provider.dart';

int count<T extends TasksProvider>(T vm) => vm.state.count;
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['(T ^vm^)'],
    );
  }

  Future<void> test_nullableProvider() {
    const code = '''
import 'tasks_provider.dart';

int count(TasksProvider? vm) => vm?.state.count ?? 0;
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['TasksProvider? ^vm^)'],
    );
  }

  Future<void> test_fieldFormalParameter() {
    const code = '''
import 'tasks_provider.dart';

final class Reader {
  final TasksProvider vm;

  const Reader(this.vm);
}
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['this.^vm^)'],
    );
  }

  Future<void> test_twoProvidersInOneList() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
import 'tasks_provider.dart';

void merge(TasksProvider from, {required TasksProvider into}) {}
''',
  );
}
