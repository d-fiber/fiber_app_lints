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

import 'package:fiber_app_lints/src/rules/provider/provider_file_name.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ProviderFileNameTest);
  });
}

/// A provider named `TasksProvider`, with its state.
const String _tasks = '''
import 'package:fiber_app/fiber_app.dart';

final class TasksState {
  int count = 0;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''';

@reflectiveTest
final class ProviderFileNameTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ProviderFileName();
    super.setUp();
  }

  Future<void> test_viewModelFile() async {
    await assertInFile(
      file: 'tasks/tasks_view_model.dart',
      code: _tasks,
      at: <String>['TasksProvider'],
    );
    expect(
      result.diagnostics.single.correctionMessage,
      'Rename the file to tasks_provider.dart.',
    );
  }

  Future<void> test_providerFile() =>
      assertInFile(file: 'tasks/tasks_provider.dart', code: _tasks);

  Future<void> test_otherClasses() => assertInFile(
    file: 'tasks/task_tile.dart',
    code: 'final class TaskTile {}\n',
  );
  Future<void> test_acronymAndPrivateNames() async {
    const code = '''
import 'package:fiber_app/fiber_app.dart';

final class ClientState {}

final class HTTPClientProvider extends ProviderNotifier<ClientState> {
  HTTPClientProvider() : super(ClientState());
}

final class _CacheViewModel extends ProviderNotifier<ClientState> {
  _CacheViewModel() : super(ClientState());
}

_CacheViewModel cache() => _CacheViewModel();
''';
    await assertInFile(
      file: 'client/client.dart',
      code: code,
      at: <String>['^HTTPClientProvider^ extends', '^_CacheViewModel^ extends'],
    );
    expect(
      result.diagnostics.map((diagnostic) => diagnostic.correctionMessage),
      <String>[
        'Rename the file to http_client_provider.dart.',
        'Rename the file to cache_provider.dart.',
      ],
    );
  }

  Future<void> test_generatedOrAbstract() async {
    const base = '''
import 'package:fiber_app/fiber_app.dart';

abstract class BaseProvider<S> extends ProviderNotifier<S> {
  BaseProvider(super.state);
}
''';
    await assertInFile(file: 'base/base.dart', code: base);
    await assertInFile(file: 'tasks/tasks.g.dart', code: _tasks);
  }
}
