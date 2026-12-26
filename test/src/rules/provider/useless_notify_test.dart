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

import 'package:fiber_app_lints/src/rules/provider/useless_notify.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() => defineReflectiveSuite(() => defineReflectiveTests(UselessNotifyTest));

@reflectiveTest
final class UselessNotifyTest extends AppRuleTest {
  @override
  void setUp() {
    rule = UselessNotify();
    super.setUp();
  }

  /// A provider whose class holds [body].
  String _provider(String body) =>
      '''
import 'package:fiber_app/mobile.dart';

final class Source {
  void listen(void Function(int value) onData) {}
}

final class TasksState {
  int count = 0;

  List<int> items = <int>[];

  void reset() {}
}

void fill(TasksState state) {}

final class TasksProvider extends ProviderNotifier<TasksState> {
  final Source source = Source();

$body
}
''';

  Future<void> _assert({required String body, List<String> at = const <String>[]}) =>
      assertInFile(file: 'tasks/tasks_provider.dart', code: _provider(body), at: at);

  Future<void> test_nothingWritten() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void refresh() {
    print('refresh');
    notifyListeners();
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_written() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void setCount(int count) {
    state.count = count;
    notifyListeners();
  }

  void next() {
    state.count++;
    notifyListeners();
  }
''',
  );

  Future<void> test_writtenAfter() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void setCount(int count) {
    notifyListeners();
    state.count = count;
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_changedInPlace() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void add(int item) {
    state.items.add(item);
    notifyListeners();
  }

  void reset() {
    state.reset();
    notifyListeners();
  }

  void filled() {
    fill(state);
    notifyListeners();
  }
''',
  );

  Future<void> test_throughAHelper() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void reset() {
    _clear();
    notifyListeners();
  }

  void _clear() => state.count = 0;
''',
  );

  Future<void> test_helperThatWritesNothing() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void reset() {
    _log();
    notifyListeners();
  }

  void _log() => print('reset');
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_closureThatForwards() => _assert(
    body: '''
  TasksProvider() : super(TasksState()) {
    source.listen((_) => notifyListeners());
    source.listen((_) {
      notifyListeners();
    });
  }
''',
  );

  Future<void> test_closureThatDecides() => _assert(
    body: '''
  TasksProvider() : super(TasksState()) {
    source.listen((value) {
      if (value > 0) {
        notifyListeners();
      }
    });
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_afterAnAwait() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  Future<void> reload() async {
    await Future<void>.value();
    notifyListeners();
  }
''',
  );

  Future<void> test_outsideAProviderFile() => assertInFile(
    file: 'tasks/tasks_helper.dart',
    code: _provider('''
  TasksProvider() : super(TasksState());

  void refresh() => notifyListeners();
'''),
  );

  Future<void> test_privateHelperThatOnlyNotifies() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void add(int value) {
    state.items.add(value);
    _refresh();
  }

  void reload() {
    _refresh();
  }

  void _refresh() {
    notifyListeners();
  }
''',
    at: <String>[],
  );

  Future<void> test_privateHelperNeverCalledAfterAWrite() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void reload() {
    _refresh();
  }

  void _refresh() {
    notifyListeners();
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_aReadIsNotAChange() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void check(int value) {
    state.items.contains(value);
    state.items.where((item) => item > value);
    notifyListeners();
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_insideAnAwaitFor() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  Future<void> follow(Stream<int> values) async {
    await for (final _ in values) {
      notifyListeners();
    }
  }
''',
  );

  Future<void> test_aLocalNamedState() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void preview() {
    final state = TasksState();
    state.count = 1;
    notifyListeners();
  }
''',
    at: <String>['notifyListeners()'],
  );
}
