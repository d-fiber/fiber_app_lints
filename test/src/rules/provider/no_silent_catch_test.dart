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

import 'package:fiber_app_lints/src/rules/provider/no_silent_catch.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoSilentCatchTest);
  });
}

@reflectiveTest
final class NoSilentCatchTest extends AppRuleTest {
  @override
  void setUp() {
    rule = NoSilentCatch();
    super.setUp();
  }

  String _provider(String body) =>
      '''
import 'package:fiber_app/fiber_app.dart';

final class TaskLogs {
  const TaskLogs();

  void notSaved() {}
}

extension TaskLogsExtension on LogGroups {
  TaskLogs get tasks => const TaskLogs();
}

final class TasksState {
  String? error;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

  void save() {
    try {
      print('save');
    } $body
  }
}
''';

  Future<void> test_silent() {
    final code = _provider('on FormatException {\n      return;\n    }');
    return assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: code,
      at: <String>['} ^on^ FormatException'],
    );
  }

  Future<void> test_silentCatchAll() {
    final code = _provider('catch (_) {}');
    return assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: code,
      at: <String>['} ^catch^ (_)'],
    );
  }

  Future<void> test_logged() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code: _provider('catch (_) {\n      log.tasks.notSaved();\n    }'),
  );

  Future<void> test_loggedThroughThis() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code: _provider('catch (_) {\n      this.log.tasks.notSaved();\n    }'),
  );

  Future<void> test_inTheState() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code: _provider("catch (_) {\n      state.error = 'Not saved.';\n    }"),
  );

  Future<void> test_thrownAgain() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code: _provider('catch (_) {\n      rethrow;\n    }'),
  );

  Future<void> test_outsideAProvider() => assertInFile(
    file: 'tasks/widgets/task_tile.dart',
    code: '''
void save() {
  try {
    print('save');
  } catch (_) {}
}
''',
  );
  Future<void> test_loggedThroughAPrefix() {
    newFile('$testPackageLibPath/log.dart', '''
final class LogWriter {
  const LogWriter();

  void error(String message) {}
}

const LogWriter log = LogWriter();
''');
    return assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

import '../log.dart' as log;

final class TasksState {}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

  void save() {
    try {
      print('save');
    } catch (_) {
      log.log.error('Not saved.');
    }
  }
}
''',
    );
  }

  Future<void> test_inTheStateOtherwise() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class Offline implements Exception {}

final class NotAllowed implements Exception {}

final class NotFound implements Exception {}

final class TasksState {
  String? error;
  int failures = 0;
  List<String> errors = <String>[];
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

  void save() {
    try {
      print('save');
    } on FormatException {
      this.state.error = 'Not saved.';
    } on Offline {
      state.failures++;
    } on NotAllowed {
      state.errors.add('Not saved.');
    } on NotFound {
      state.errors[0] = 'Not saved.';
    } catch (_) {
      state..error = 'Not saved.';
    }
  }
}
''',
  );

  Future<void> test_handledByAHelper() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class TaskLogs {
  const TaskLogs();

  void notSaved() {}
}

extension TaskLogsExtension on LogGroups {
  TaskLogs get tasks => const TaskLogs();
}

final class TasksState {
  String? error;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

  void save() {
    try {
      print('save');
    } on FormatException catch (error) {
      _fail(error);
    } catch (_) {
      state.fail();
    }
  }

  void _fail(Object error) => log.tasks.notSaved();
}

extension on TasksState {
  void fail() => error = 'Not saved.';
}
''',
  );

  Future<void> test_helperThatHidesTheError() {
    final code = _provider('''
catch (error) {
      _forget(error);
    }
  }

  void _forget(Object error) {
    _forget(error);
''');
    return assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: code,
      at: <String>['} ^catch^ (error)'],
    );
  }

  Future<void> test_silentInAClosure() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';

final class TasksState {}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

  void save() {
    final run = () {
      try {
        print('save');
      } on FormatException catch (_) {}
    };
    run();
  }
}
''';
    return assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: code,
      at: <String>['} ^on^ FormatException'],
    );
  }

  Future<void> test_silentInAPartOfAProvider() {
    newFile('$testPackageLibPath/tasks/tasks_provider.dart', '''
import 'package:fiber_app/fiber_app.dart';

part 'tasks_saving.dart';

final class TasksState {}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''');
    const code = '''
part of 'tasks_provider.dart';

extension on TasksProvider {
  void save() {
    try {
      print('save');
    } catch (_) {}
  }
}
''';
    return assertInFile(
      file: 'tasks/tasks_saving.dart',
      code: code,
      at: <String>['} ^catch^ (_)'],
    );
  }

  Future<void> test_aLocalNamedStateIsNotTheState() {
    final code = _provider('''
catch (_) {
      final state = TasksState();
      state.error = 'Not saved.';
    }''');
    return assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: code,
      at: <String>['^catch^ (_)'],
    );
  }

  Future<void> test_writtenThroughThisState() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code: _provider('''
catch (_) {
      this.state.error = 'Not saved.';
    }'''),
  );
}
