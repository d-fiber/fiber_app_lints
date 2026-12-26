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

import 'package:fiber_app_lints/src/rules/provider/notify_after_write.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() => defineReflectiveSuite(() => defineReflectiveTests(NotifyAfterWriteTest));

@reflectiveTest
final class NotifyAfterWriteTest extends AppRuleTest {
  @override
  void setUp() {
    rule = NotifyAfterWrite();
    super.setUp();
  }

  /// A provider whose class holds [body], with a state of a public `count`
  /// and `items`, a private `_title` and a private `_error` that the
  /// extension of the state reads.
  String _provider(String body) =>
      '''
import 'package:fiber_app/mobile.dart';

final class Source {
  void listen(void Function(int value) onData) {}
}

final class Task {
  bool done = false;
}

final class TasksState {
  int count = 0;

  List<int> items = <int>[];

  Task task = Task();

  String _title = '';

  String? _error;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  final Source source = Source();

$body
}

extension TasksStateExtension on TasksState {
  bool get hasError => _error != null;
}
''';

  Future<void> _assert({required String body, List<String> at = const <String>[]}) =>
      assertInFile(file: 'tasks/tasks_provider.dart', code: _provider(body), at: at);

  Future<void> test_publicFieldWithoutNotify() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void setCount(int count) {
    state.count = count;
  }
''',
    at: <String>['state.count = count'],
  );

  Future<void> test_publicFieldNotified() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void setCount(int count) {
    state.count = count;
    notifyListeners();
  }
''',
  );

  Future<void> test_notifiedBeforeTheWrite() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void setCount(int count) {
    notifyListeners();
    state.count = count;
  }
''',
    at: <String>['state.count = count'],
  );

  Future<void> test_privateFieldOnlyTheProviderReads() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void setTitle(String title) {
    state._title = title;
  }

  bool get canSave => true;

  void save() => print(state._title);
''',
  );

  Future<void> test_privateFieldTheExtensionReads() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void fail(String error) {
    state._error = error;
  }
''',
    at: <String>['state._error = error'],
  );

  Future<void> test_privateFieldAPublicGetterReads() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  String get title => state._title;

  void setTitle(String title) {
    state._title = title;
  }
''',
    at: <String>['state._title = title'],
  );

  Future<void> test_helperThatNotifies() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void setTitle(String title) {
    state._title = title;
    state._error = null;
    _clearError();
  }

  void _clearError() {
    if (state._error == null) {
      return;
    }
    notifyListeners();
  }
''',
  );

  Future<void> test_helperThatWritesSilently() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void reset() {
    _clear();
  }

  void _clear() {
    state.count = 0;
  }
''',
    at: <String>['^_clear()^;\n  }'],
  );

  Future<void> test_recursiveHelpers() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void up(int times) {
    _step(times);
    notifyListeners();
  }

  void _step(int times) {
    if (times > 0) {
      state.count++;
      _step(times - 1);
    }
  }
''',
  );

  Future<void> test_compoundWrites() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void add(int step) {
    state.count += step;
  }

  void next() {
    state.count++;
  }

  void cascade() {
    this.state..count = 0;
  }
''',
    at: <String>['state.count += step', 'state.count++', '..count = 0'],
  );

  Future<void> test_listChangedInPlace() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void add(int item) {
    state.items.add(item);
  }

  void replace(int item) {
    state.items[0] = item;
  }

  void first() => print(state.items.first);
''',
    at: <String>['state.items.add(item)', 'state.items[0] = item'],
  );

  Future<void> test_closureOfTheConstructor() => _assert(
    body: '''
  TasksProvider() : super(TasksState()) {
    source.listen((value) {
      state.count = value;
    });
    source.listen((value) {
      state.count = value;
      notifyListeners();
    });
  }
''',
    at: <String>['state.count = value'],
  );

  Future<void> test_closureNotifiedAfter() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void addAll(List<int> items) {
    items.forEach((item) {
      state.items.add(item);
    });
    notifyListeners();
  }
''',
  );

  Future<void> test_tornOffListener() => _assert(
    body: '''
  TasksProvider() : super(TasksState()) {
    source.listen(_onCount);
  }

  void _onCount(int count) {
    state.count = count;
  }
''',
    at: <String>['state.count = count'],
  );

  Future<void> test_privateHelperNotTornOff() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void reset() {
    _clear();
    notifyListeners();
  }

  void _clear() {
    state.count = 0;
    state.items.forEach((item) => state.items.remove(item));
  }
''',
  );

  Future<void> test_initStateBeforeItsFirstAwait() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  @override
  Future<void> initState(Object? context) async {
    state.count = 1;
    await Future<void>.value();
    state.count = 2;
    notifyListeners();
  }
''',
  );

  Future<void> test_initStateAfterItsFirstAwait() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  @override
  Future<void> initState(Object? context) async {
    await Future<void>.value();
    state.count = 2;
  }
''',
    at: <String>['state.count = 2'],
  );

  Future<void> test_asyncMethod() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  Future<void> load() async {
    await Future<void>.value();
    state.count = 1;
    notifyListeners();
  }

  Future<void> reload() async {
    state.count = 0;
    notifyListeners();
    await Future<void>.value();
    state.count = 3;
  }
''',
    at: <String>['state.count = 3'],
  );

  Future<void> test_lifecycleHook() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void visible() {
    state.count = 5;
  }
''',
    at: <String>['state.count = 5'],
  );

  Future<void> test_dispose() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void dispose() {
    state.items.clear();
  }
''',
  );

  Future<void> test_outsideAProviderFile() => assertInFile(
    file: 'tasks/tasks_helper.dart',
    code: _provider('''
  TasksProvider() : super(TasksState());

  void setCount(int count) {
    state.count = count;
  }
'''),
  );

  Future<void> test_aFieldOfAModelOfTheState() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void clear(int index) {
    state.items[index] = 0;
  }

  void rename() {
    state.task.done = true;
  }
''',
    at: <String>['state.items[index] = 0', 'state.task.done = true'],
  );

  Future<void> test_listenerOfAPrivateHelper() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void start() {
    _follow();
    notifyListeners();
  }

  void _follow() {
    source.listen((value) {
      state.count = value;
    });
  }
''',
    at: <String>['state.count = value'],
  );

  Future<void> test_listenerFollowedByANotify() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void start() {
    source.listen((value) {
      state.count = value;
    });
    notifyListeners();
  }
''',
    at: <String>['state.count = value'],
  );

  Future<void> test_closureThatRunsOnTheSpot() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void addAll(List<int> values) {
    values.forEach((value) {
      state.items.add(value);
    });
    notifyListeners();
  }

  void addSome(List<int> values) {
    _add(values);
  }

  void _add(List<int> values) {
    values.forEach((value) {
      state.items.add(value);
    });
  }
''',
    at: <String>['^_add(values)^;'],
  );

  Future<void> test_anotherObjectOfTheStateClass() => _assert(
    body: '''
  TasksProvider() : super(TasksState());

  void preview(TasksState other) {
    final state = TasksState();
    state.count = 1;
    other.count = 2;
  }

  static void reset(TasksState state) {
    state.count = 0;
  }
''',
  );
}
