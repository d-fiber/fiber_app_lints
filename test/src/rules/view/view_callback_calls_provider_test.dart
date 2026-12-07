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

import 'package:fiber_app_lints/src/rules/view/view_callback_calls_provider.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ViewCallbackCallsProviderTest);
  });
}

/// A view of tasks, with the callbacks of [body] in `build`.
String _view(String body) =>
    '''
import 'tasks_provider.dart';

typedef VoidCallback = void Function();

void tap(void Function() onPressed) {}

void tapLater(Future<void> Function() onPressed) {}

void tapIfShown(VoidCallback? onPressed) {}

void change(void Function(bool isShown) onChanged) {}

int select(int Function(TasksProvider provider) read) => 0;

final class Router {
  Future<void> open() async {}
}

void build(TasksProvider provider, Object context, Router router) {
$body
}
''';

@reflectiveTest
final class ViewCallbackCallsProviderTest extends AppRuleTest {
  @override
  void setUp() {
    newFile('$testPackageLibPath/tasks/tasks_provider.dart', '''
import 'package:fiber_app/fiber_app.dart';

final class TasksState {
  int count = 0;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

  void add() {}

  Future<void> open(Object context) async {}

  void setShowDone(bool isShown) {}

  void pick(Object? value) {}
}

enum Filter { all, done }

const int pageSize = 20;

final class Limits {
  static const int most = 50;
  static int last = 0;
}
''');
    rule = ViewCallbackCallsProvider();
    super.setUp();
  }

  Future<void> test_callsTheProvider() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: _view('''
  tap(() => provider.add());
  tap(() => provider.open(context));
  tap(() async {
    await provider.open(context);
  });
  change((isShown) => provider.setShowDone(isShown));
  tap(provider.add);
  select((provider) => provider.state.count);
'''),
  );

  Future<void> test_constantArguments() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: _view('''
  tap(() => provider.pick(Filter.done));
  tap(() => provider.pick('tasks'));
  tap(() => provider.pick('first' 'second'));
  tap(() => provider.pick(3));
  tap(() => provider.pick(-1));
  tap(() => provider.pick(2.5));
  tap(() => provider.pick(true));
  tap(() => provider.pick(null));
  tap(() => provider.pick(pageSize));
  tap(() => provider.pick(Limits.most));
  tap(() => provider.pick(const <int>[1, 2]));
  tap(() => provider.pick(const Duration(seconds: 1)));
'''),
  );

  Future<void> test_computedArgumentsAreStillReported() {
    final code = _view('''
  tap(() => provider.pick(pageSize + 1));
  tap(() => provider.pick('page \$pageSize'));
  tap(() => provider.pick(Limits.last));
  tap(() => provider.pick(<int>[1]));
  tap(() => provider.pick(Duration(seconds: pageSize)));
''');
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>[
        '() => provider.pick(pageSize + 1)',
        "() => provider.pick('page \$pageSize')",
        '() => provider.pick(Limits.last)',
        '() => provider.pick(<int>[1])',
        '() => provider.pick(Duration(seconds: pageSize))',
      ],
    );
  }

  Future<void> test_navigates() {
    final code = _view('''
  tap(() => router.open());
''');
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['() => router.open()'],
    );
  }

  Future<void> test_computesAnArgument() {
    final code = _view('''
  change((isShown) => provider.setShowDone(!isShown));
''');
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['(isShown) => provider.setShowDone(!isShown)'],
    );
  }

  Future<void> test_doesTwoThings() {
    final code = _view('''
  tap(() {
    provider.add();
    provider.add();
  });
''');
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['() {\n    provider.add();\n    provider.add();\n  }'],
    );
  }

  Future<void> test_aWidgetOutsideAView() => assertInFile(
    file: 'tasks/widgets/task_tile.dart',
    code: _view('''
  tap(() => router.open());
''').replaceFirst("'tasks_provider.dart'", "'../tasks_provider.dart'"),
  );

  Future<void> test_returnsTheCallInABlock() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: _view('''
  tapLater(() {
    return provider.open(context);
  });
'''),
  );

  Future<void> test_throughATypedefAndANullableType() {
    final code = _view('''
  tapIfShown(() => router.open());
''');
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['() => router.open()'],
    );
  }

  Future<void> test_aCascadeOnTheProvider() {
    final code = _view('''
  tap(() => provider..add()..add());
''');
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['() => provider..add()..add()'],
    );
  }

  Future<void> test_throughALocalOrAConditional() {
    final code = _view('''
  final VoidCallback onOpen = () {
    router.open();
  };
  final VoidCallback onAdd = () => provider.add();
  final label = () => 'Tasks';
  final isShown = provider.state.count > 0;
  tap(onOpen);
  tap(onAdd);
  tapIfShown(isShown ? () => router.open() : null);
  print(label());
''');
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>[
        '() {\n    router.open();\n  }',
        '? ^() => router.open()^ :',
      ],
    );
  }

  Future<void> test_aPartOfAView() {
    newFile(
      '$testPackageLibPath/tasks/tasks_view.dart',
      "import 'tasks_provider.dart';\n\npart 'tasks_view_actions.dart';\n",
    );
    const code = '''
part of 'tasks_view.dart';

void tap(void Function() onPressed) {}

void build(TasksProvider provider) {
  tap(() => provider.add());
  tap(() => print(provider));
}
''';
    return assertInFile(
      file: 'tasks/tasks_view_actions.dart',
      code: code,
      at: <String>['() => print(provider)'],
    );
  }

  Future<void> test_valuesOfAClosureAround() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: _view('''
  select((item) {
    tap(() => provider.open(item));
    return 0;
  });
'''),
  );
}
