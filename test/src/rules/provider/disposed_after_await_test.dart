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

import 'package:fiber_app_lints/src/fixes/provider/add_disposed_guard.dart';
import 'package:fiber_app_lints/src/rules/provider/disposed_after_await.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(DisposedAfterAwaitTest);
  });
}

@reflectiveTest
final class DisposedAfterAwaitTest extends AppRuleTest {
  static const String _file = 'tasks/tasks_provider.dart';

  @override
  void setUp() {
    rule = DisposedAfterAwait();
    super.setUp();
  }

  /// A provider of tasks with [members].
  static String _provider(String members) =>
      '''
import 'package:fiber_app/fiber_app.dart';

final class TasksState {
  List<String> tasks = <String>[];
  int count = 0;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

  Future<List<String>> _load() async => <String>[];

  Stream<String> _watch() => Stream<String>.value('a');

$members
}
''';

  Future<void> test_writeAfterAnAwait() {
    final code = _provider('''
  Future<void> refresh() async {
    final tasks = await _load();
    state.tasks = tasks;
    notifyListeners();
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['state.tasks = tasks'],
    );
  }

  Future<void> test_notifyAfterAnAwait() {
    final code = _provider('''
  Future<void> refresh() async {
    await _load();
    notifyListeners();
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['notifyListeners()'],
    );
  }

  Future<void> test_everyKindOfWrite() {
    final code = _provider('''
  Future<void> add() async {
    await _load();
    state.tasks.add('a');
  }

  Future<void> count() async {
    await _load();
    state.count++;
  }

  Future<void> reset() async {
    await _load();
    state..count = 0;
  }

  Future<void> load() async {
    state.tasks = await _load();
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>[
        "state.tasks.add('a')",
        'state.count++',
        '..count = 0',
        'state.tasks = await _load()',
      ],
    );
  }

  Future<void> test_eachAwaitOnce() {
    final code = _provider('''
  Future<void> refresh() async {
    await _load();
    state.count = 1;
    notifyListeners();
    await _load();
    state.count = 2;
    notifyListeners();
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['state.count = 1', 'state.count = 2'],
    );
  }

  Future<void> test_checked() => assertInFile(
    file: _file,
    code: _provider('''
  Future<void> returns() async {
    await _load();
    if (disposed) return;
    notifyListeners();
  }

  Future<void> returnsInABlock() async {
    await _load();
    if (disposed) {
      return;
    }
    notifyListeners();
  }

  Future<void> throws() async {
    await _load();
    if (this.disposed || state.count > 1) {
      throw Exception('gone');
    }
    notifyListeners();
  }

  Future<void> comparesToTrue() async {
    await _load();
    if (disposed == true) {
      return;
    }
    notifyListeners();
  }

  Future<void> inside() async {
    await _load();
    if (!disposed) {
      state.count = 1;
      notifyListeners();
    }
  }

  Future<void> insideAComparison() async {
    await _load();
    if (disposed == false && state.count > 0) notifyListeners();
  }

  Future<void> inTheElse() async {
    await _load();
    if (disposed) {
      state.tasks.length;
    } else {
      notifyListeners();
    }
  }

  Future<void> checkedHigher(bool isShown) async {
    await _load();
    if (disposed) return;
    if (isShown) {
      state.count = 1;
      notifyListeners();
    }
  }
'''),
  );

  Future<void> test_checkedTooEarlyOrWithoutLeaving() {
    final code = _provider('''
  Future<void> before() async {
    if (disposed) return;
    await _load();
    state.count = 1;
  }

  Future<void> staying() async {
    await _load();
    if (disposed) {
      state.tasks.length;
    }
    state.count = 2;
  }

  Future<void> aside(bool isShown) async {
    await _load();
    if (isShown) {
      if (disposed) return;
    }
    state.count = 3;
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['state.count = 1', 'state.count = 2', 'state.count = 3'],
    );
  }

  Future<void> test_closures() {
    final code = _provider('''
  Future<void> outer() async {
    final load = () async {
      await _load();
    };
    await Future<void>.value();
    _later(() {
      state.count = 1;
    });
    load();
  }

  void inner() {
    _later(() async {
      await _load();
      state.count = 2;
    });
  }

  void _later(void Function() run) {}
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['state.count = 2'],
    );
  }

  Future<void> test_awaitFor() {
    final code = _provider('''
  Future<void> follow() async {
    await for (final task in _watch()) {
      state.tasks.add(task);
    }
  }

  Future<void> followChecked() async {
    await for (final task in _watch()) {
      if (disposed) return;
      state.tasks.add(task);
    }
  }

  Future<void> followThenCount() async {
    await for (final task in _watch()) {
      if (disposed) return;
      task.length;
    }
    state.count = 1;
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['state.tasks.add(task)', 'state.count = 1'],
    );
  }

  Future<void> test_awaitThatDoesNotComeBefore() => assertInFile(
    file: _file,
    code: _provider('''
  Future<void> branches(bool isShown) async {
    if (isShown) {
      await _load();
    } else {
      notifyListeners();
    }
  }

  Future<void> leaves(bool isShown) async {
    if (isShown) {
      await _load();
      return;
    }
    notifyListeners();
  }

  Future<void> after() async {
    notifyListeners();
    await _load();
  }
'''),
  );

  Future<void> test_awaitLaterInALoop() {
    final code = _provider('''
  Future<void> poll() async {
    while (state.count < 3) {
      state.count = state.count + 1;
      await _load();
    }
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['state.count = state.count + 1'],
    );
  }

  Future<void> test_notAProvider() => assertInFile(
    file: 'tasks/tasks_cache.dart',
    code: '''
final class TasksCache {
  int count = 0;

  Future<void> refresh() async {
    await Future<void>.value();
    count++;
    notifyListeners();
  }

  void notifyListeners() {}
}
''',
  );

  Future<void> test_fixAddsTheCheck() async {
    // Arrange
    final code = _provider('''
  Future<void> refresh(bool isShown) async {
    if (isShown) {
      final tasks = await _load();
      state.tasks = tasks;
      notifyListeners();
    }
  }
''');
    await assertInFile(
      file: _file,
      code: code,
      at: <String>['state.tasks = tasks'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: AddDisposedGuard.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      code.replaceFirst(
        '      state.tasks = tasks;\n',
        '      if (disposed) return;\n'
            '      state.tasks = tasks;\n',
      ),
    );
  }

  Future<void> test_fixInAnAwaitFor() async {
    // Arrange
    final code = _provider('''
  Future<void> follow() async {
    await for (final task in _watch()) {
      task.length;
      state.tasks.add(task);
    }
  }
''');
    await assertInFile(
      file: _file,
      code: code,
      at: <String>['state.tasks.add(task)'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: AddDisposedGuard.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      code.replaceFirst(
        '      state.tasks.add(task);\n',
        '      if (disposed) return;\n'
            '      state.tasks.add(task);\n',
      ),
    );
  }

  Future<void> test_noFixInTheStatementOfTheAwait() async {
    // Arrange
    final code = _provider('''
  Future<void> load() async {
    state.tasks = await _load();
  }
''');
    await assertInFile(
      file: _file,
      code: code,
      at: <String>['state.tasks = await _load()'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: AddDisposedGuard.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_noFixWhenAValueIsReturned() async {
    // Arrange
    final code = _provider('''
  Future<int> count() async {
    await _load();
    state.count = 1;
    return state.count;
  }
''');
    await assertInFile(
      file: _file,
      code: code,
      at: <String>['state.count = 1'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: AddDisposedGuard.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_helperAfterAnAwait() => assertInFile(
    file: _file,
    code: _provider('''
  Future<void> refresh() async {
    final tasks = await _load();
    _show(tasks);
  }

  Future<void> reload() async {
    final tasks = await _load();
    if (disposed) return;
    _show(tasks);
  }

  Future<void> tell() async {
    await _load();
    super.notifyListeners();
  }

  void _show(List<String> tasks) {
    state.tasks = tasks;
    notifyListeners();
  }
'''),
    at: <String>[
      '^_show(tasks)^;\n  }\n\n  Future<void> reload',
      'super.notifyListeners()',
    ],
  );

  Future<void> test_checkAfterAnAwaitOfTheCondition() => assertInFile(
    file: _file,
    code: _provider('''
  Future<bool> _confirm() async => true;

  Future<void> remove() async {
    if (await _confirm() && !disposed) {
      state.count = 0;
    }
  }

  Future<void> clear() async {
    if (!disposed && await _confirm()) {
      state.count = 1;
    }
  }
'''),
    at: <String>['state.count = 1'],
  );

  Future<void> test_aLocalNamedState() => assertInFile(
    file: _file,
    code: _provider('''
  Future<void> preview() async {
    final state = TasksState();
    await _load();
    state.count = 1;
  }
'''),
  );

  Future<void> test_fixKeepsTheCommentWithItsLine() async {
    // Arrange
    final code = _provider('''
  Future<void> refresh() async {
    final tasks = await _load();
    // The list the screen shows.
    state.tasks = tasks;
  }
''');
    await assertInFile(
      file: _file,
      code: code,
      at: <String>['state.tasks = tasks'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: AddDisposedGuard.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      code.replaceFirst(
        '    // The list the screen shows.\n',
        '    if (disposed) return;\n'
            '    // The list the screen shows.\n',
      ),
    );
  }

  Future<void> test_callbacksThatRunLater() {
    final code = _provider('''
  void viaThen() {
    _load().then((tasks) {
      state.tasks = tasks;
    });
  }

  void viaArrow() {
    _load().then((tasks) => state.count = tasks.length);
  }

  void viaCatchError() {
    _load().catchError((Object error) {
      notifyListeners();
      return <String>[];
    });
  }

  void viaWhenComplete() {
    _load().whenComplete(() {
      state.count = 3;
    });
  }

  void viaTimer() {
    Timer(Duration.zero, () {
      state.count = 4;
    });
  }

  void viaDelayed() {
    Future<void>.delayed(Duration.zero, () {
      state.count = 6;
    });
  }

  void viaFuture() {
    Future<void>(() {
      state.count = 7;
    });
  }
''');
    return assertInFile(
      file: _file,
      code: 'import \'dart:async\';\n$code',
      at: <String>[
        '^state.tasks = tasks^;',
        'state.count = tasks.length',
        '^notifyListeners()^;\n      return',
        'state.count = 3',
        'state.count = 4',
        'state.count = 6',
        'state.count = 7',
      ],
    );
  }

  Future<void> test_callbacksThatRunLaterChecked() => assertInFile(
    file: _file,
    code:
        'import \'dart:async\';\n'
        '''${_provider('''
  void viaThen() {
    _load().then((tasks) {
      if (disposed) return;
      state.tasks = tasks;
      notifyListeners();
    });
  }

  void viaTimer() {
    Timer(Duration.zero, () {
      if (!disposed) {
        state.count = 4;
      }
    });
  }

  void viaListen() {
    _watch().listen((task) {
      state.tasks.add(task);
    });
  }

  void viaAnotherFunction() {
    _later(() {
      state.count = 1;
    });
  }

  void _later(void Function() run) {}
''')}''',
  );

  Future<void> test_fixInACallbackThatRunsLater() async {
    // Arrange
    final code =
        'import \'dart:async\';\n'
        '''${_provider('''
  void refresh() {
    _load().then((tasks) {
      final sorted = tasks.toList();
      state.tasks = sorted;
      notifyListeners();
    });
  }
''')}''';
    await assertInFile(
      file: _file,
      code: code,
      at: <String>['state.tasks = sorted'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: AddDisposedGuard.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      code.replaceFirst(
        '      state.tasks = sorted;\n',
        '      if (disposed) return;\n'
            '      state.tasks = sorted;\n',
      ),
    );
  }

  Future<void> test_noFixInACallbackWithAnArrowOrAValue() async {
    // Arrange
    final code =
        'import \'dart:async\';\n'
        '''${_provider('''
  void refresh() {
    _load().then((tasks) => state.count = tasks.length);
  }
''')}''';
    await assertInFile(
      file: _file,
      code: code,
      at: <String>['state.count = tasks.length'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: AddDisposedGuard.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }
}
