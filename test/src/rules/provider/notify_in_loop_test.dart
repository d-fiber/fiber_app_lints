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

import 'package:fiber_app_lints/src/fixes/provider/move_notify_after_loop.dart';
import 'package:fiber_app_lints/src/rules/provider/notify_in_loop.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() => defineReflectiveSuite(() => defineReflectiveTests(NotifyInLoopTest));

@reflectiveTest
final class NotifyInLoopTest extends AppRuleTest {
  static const String _file = 'tasks/tasks_provider.dart';

  @override
  void setUp() {
    rule = NotifyInLoop();
    super.setUp();
  }

  /// A provider whose class holds [body].
  String _provider(String body) =>
      '''
import 'package:fiber_app/mobile.dart';

final class Task {
  int id = 0;

  bool isDone = false;
}

final class TasksState {
  List<Task> tasks = <Task>[];

  Map<int, Task> byId = <int, Task>{};
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

$body
}
''';

  Future<void> _assert({required String body, List<String> at = const <String>[]}) =>
      assertInFile(file: _file, code: _provider(body), at: at);

  Future<void> test_forIn() => _assert(
    body: '''
  void markAll() {
    for (final task in state.tasks) {
      task.isDone = true;
      notifyListeners();
    }
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_forWithACondition() => _assert(
    body: '''
  void markEven() {
    for (var index = 0; index < state.tasks.length; index++) {
      if (index.isEven) {
        state.tasks[index].isDone = true;
        notifyListeners();
      }
    }
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_while() => _assert(
    body: '''
  void popDone() {
    while (state.tasks.isNotEmpty && state.tasks.last.isDone) {
      state.tasks.removeLast();
      notifyListeners();
    }
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_forEach() => _assert(
    body: '''
  void markAll() {
    state.tasks.forEach((task) {
      task.isDone = true;
      notifyListeners();
    });
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_aHelperThatNotifies() => _assert(
    body: '''
  void markAll() {
    for (final task in state.tasks) {
      _mark(task);
    }
  }

  void _mark(Task task) {
    task.isDone = true;
    notifyListeners();
  }
''',
    at: <String>['_mark(task)'],
  );

  Future<void> test_aNotifyThenAReturn() => _assert(
    body: '''
  void mark(int id) {
    for (final task in state.tasks) {
      if (task.id == id) {
        task.isDone = true;
        notifyListeners();
        return;
      }
    }
  }
''',
  );

  Future<void> test_aNotifyThenABreak() => _assert(
    body: '''
  void markFirst() {
    for (final task in state.tasks) {
      if (!task.isDone) {
        task.isDone = true;
        notifyListeners();
        break;
      }
    }
  }
''',
  );

  Future<void> test_aLoopThatAwaits() => _assert(
    body: '''
  Future<void> markSlowly() async {
    for (final task in state.tasks) {
      task.isDone = true;
      notifyListeners();
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
''',
  );

  Future<void> test_anAwaitFor() => _assert(
    body: '''
  Future<void> follow(Stream<Task> tasks) async {
    await for (final task in tasks) {
      state.tasks.add(task);
      notifyListeners();
    }
  }
''',
  );

  Future<void> test_afterTheLoop() => _assert(
    body: '''
  void markAll() {
    for (final task in state.tasks) {
      task.isDone = true;
    }
    notifyListeners();
  }
''',
  );

  Future<void> test_aClosureThatRunsOnce() => _assert(
    body: '''
  void add(Task task) {
    state.byId.putIfAbsent(task.id, () {
      notifyListeners();
      return task;
    });
  }
''',
  );

  Future<void> test_fixMovesTheNotifyAfterTheLoop() async {
    // Arrange
    final code = _provider('''
  void markAll() {
    for (final task in state.tasks) {
      task.isDone = true;
      notifyListeners();
    }
  }
''');
    await assertInFile(file: _file, code: code, at: <String>['notifyListeners()']);

    // Act
    final files = await EditorFix(result).apply(factory: MoveNotifyAfterLoop.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      code.replaceFirst(
        '      task.isDone = true;\n      notifyListeners();\n    }\n',
        '      task.isDone = true;\n    }\n    notifyListeners();\n',
      ),
    );
  }

  Future<void> test_fixMovesTheNotifyAfterForEach() async {
    // Arrange
    final code = _provider('''
  void markAll() {
    state.tasks.forEach((task) {
      task.isDone = true;
      notifyListeners();
    });
  }
''');
    await assertInFile(file: _file, code: code, at: <String>['notifyListeners()']);

    // Act
    final files = await EditorFix(result).apply(factory: MoveNotifyAfterLoop.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      code.replaceFirst(
        '      task.isDone = true;\n      notifyListeners();\n    });\n',
        '      task.isDone = true;\n    });\n    notifyListeners();\n',
      ),
    );
  }

  Future<void> test_fixOnlyRemovesWhenANotifyFollows() async {
    // Arrange
    final code = _provider('''
  void markAll() {
    for (final task in state.tasks) {
      task.isDone = true;
      notifyListeners();
    }
    notifyListeners();
  }
''');
    await assertInFile(file: _file, code: code, at: <String>['notifyListeners()']);

    // Act
    final files = await EditorFix(result).apply(factory: MoveNotifyAfterLoop.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      code.replaceFirst('      task.isDone = true;\n      notifyListeners();\n', '      task.isDone = true;\n'),
    );
  }

  Future<void> test_noFixWhenTheLoopReturns() async {
    // Arrange
    final code = _provider('''
  void markUntil(int id) {
    for (final task in state.tasks) {
      if (task.id == id) return;
      task.isDone = true;
      notifyListeners();
    }
  }
''');
    await assertInFile(file: _file, code: code, at: <String>['notifyListeners()']);

    // Act
    final files = await EditorFix(result).apply(factory: MoveNotifyAfterLoop.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_aLoopWithAnAwaitFor() => _assert(
    body: '''
  Future<void> follow(List<Stream<Task>> streams) async {
    for (final stream in streams) {
      await for (final task in stream) {
        state.tasks.add(task);
      }
      notifyListeners();
    }
  }
''',
  );

  Future<void> test_fixMovesTheNotifyAfterAWhile() async {
    // Arrange
    final code = _provider('''
  void popDone() {
    while (state.tasks.isNotEmpty) {
      state.tasks.removeLast();
      notifyListeners();
    }
  }
''');
    await assertInFile(file: _file, code: code, at: <String>['notifyListeners()']);

    // Act
    final files = await EditorFix(result).apply(factory: MoveNotifyAfterLoop.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      code.replaceFirst(
        '      state.tasks.removeLast();\n      notifyListeners();\n    }\n',
        '      state.tasks.removeLast();\n    }\n    notifyListeners();\n',
      ),
    );
  }

  Future<void> test_noFixWhenTheLoopThrowsOrJumpsOut() async {
    // Arrange
    final code = _provider('''
  void markAll() {
    outer:
    for (final task in state.tasks) {
      if (task.id < 0) throw 'negative';
      if (task.id == 0) continue outer;
      if (task.id > 100) break outer;
      task.isDone = true;
      notifyListeners();
    }
  }
''');
    await assertInFile(file: _file, code: code, at: <String>['notifyListeners()']);

    // Act
    final files = await EditorFix(result).apply(factory: MoveNotifyAfterLoop.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }
}
