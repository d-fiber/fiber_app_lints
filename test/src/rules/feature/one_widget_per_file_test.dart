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

import 'package:fiber_app_lints/src/rules/feature/one_widget_per_file.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(OneWidgetPerFileTest);
  });
}

@reflectiveTest
final class OneWidgetPerFileTest extends AppRuleTest {
  @override
  void setUp() {
    rule = OneWidgetPerFile();
    super.setUp();
  }

  Future<void> test_theWidgetAlone() => assertInFile(
    file: 'tasks/widgets/task_list.dart',
    code: source('''
final class TaskList extends StatelessWidget {
  const TaskList();
}
'''),
  );

  Future<void> test_anotherName() {
    final code = source('''
final class TasksList extends StatelessWidget {
  const TasksList();
}
''');
    return assertInFile(
      file: 'tasks/widgets/task_list.dart',
      code: code,
      at: <String>['class ^TasksList^ extends'],
    );
  }

  Future<void> test_somethingMore() {
    final code = source('''
final class TaskList extends StatelessWidget {
  const TaskList();
}

final class Empty extends StatelessWidget {
  const Empty();
}

enum TaskFilter { all }

int countOf(List<int> tasks) => tasks.length;

extension TaskCount on List<int> {
  int get count => length;
}

mixin Tapping {}

typedef Tasks = List<int>;

extension type TaskId(int value) {}

const double gap = 8;
''');
    return assertInFile(
      file: 'tasks/widgets/task_list.dart',
      code: code,
      at: <String>[
        'class ^Empty^ extends',
        'enum ^TaskFilter^ {',
        'int ^countOf^(',
        'extension ^TaskCount^ on',
        'mixin ^Tapping^ {',
        'typedef ^Tasks^ =',
        'extension type ^TaskId^(',
        'const double ^gap^ =',
      ],
    );
  }

  Future<void> test_privateHelpers() => assertInFile(
    file: 'tasks/widgets/task_list.dart',
    code: source('''
const double _gap = 8;
final List<int> _sizes = <int>[1, 2];

final class TaskList extends StatelessWidget {
  const TaskList();
}

final class _Empty extends StatelessWidget {
  const _Empty();
}

enum _Filter { all }

int _countOf(List<int> tasks) => tasks.length;

extension on List<int> {
  int get count => length;
}

extension _Twice on int {
  int get twice => this * 2;
}

mixin _Tapping {}

typedef _Tasks = List<int>;
'''),
  );

  Future<void> test_onePublicVariableOfSeveral() => assertInFile(
    file: 'tasks/widgets/task_list.dart',
    code: source('''
const int _first = 1, second = 2;

final class TaskList extends StatelessWidget {
  const TaskList();
}
'''),
    at: <String>['^second^ = 2'],
  );

  Future<void> test_theCorrectionNamesTheWidget() async {
    newFile(
      '$testPackageLibPath/tasks/widgets/task_list.dart',
      source('''
final class TaskList extends StatelessWidget {
  const TaskList();
}

const double gap = 8;
'''),
    );
    final resolved = await resolveFile(
      '$testPackageLibPath/tasks/widgets/task_list.dart',
    );
    final diagnostic = resolved.diagnostics.singleWhere(
      (diagnostic) => diagnostic.diagnosticCode.lowerCaseName == rule.name,
    );
    expect(
      diagnostic.message,
      "'gap' is public in task_list.dart, whose only public declaration is "
      "'TaskList'.",
    );
    expect(diagnostic.correctionMessage, contains('Make it private'));
  }

  Future<void> test_theStateOfTheWidget() => assertInFile(
    file: 'tasks/widgets/task_list.dart',
    code: source('''
final class TaskList extends StatefulWidget {
  const TaskList();
}

final class _TaskListState extends State<TaskList> {}
'''),
  );

  Future<void> test_theStateOfAnotherWidget() => assertInFile(
    file: 'tasks/widgets/task_list.dart',
    code: source('''
final class TaskList extends StatelessWidget {
  const TaskList();
}

final class _Empty extends StatefulWidget {
  const _Empty();
}

final class _EmptyState extends State<_Empty> {}
'''),
  );

  Future<void> test_aPublicStateOfAnotherWidget() => assertInFile(
    file: 'tasks/widgets/task_list.dart',
    code: source('''
final class TaskList extends StatelessWidget {
  const TaskList();
}

final class _Empty extends StatefulWidget {
  const _Empty();
}

final class EmptyState extends State<_Empty> {}
'''),
    at: <String>['class ^EmptyState^ extends'],
  );

  Future<void> test_aPackageInAFolderNamedWidgets() async {
    // Arrange
    const package = 'widgets/app';
    newFile('$testPackageRootPath/$package/pubspec.yaml', 'name: app\n');
    final file = newFile(
      '$testPackageRootPath/$package/lib/src/features/tasks/tasks_provider.dart',
      'enum TaskFilter { all }\n\nfinal class TasksState {}\n',
    );

    // Assert
    await assertDiagnosticsInFile(file.path, []);
  }

  Future<void> test_aGeneratedFile() => assertInFile(
    file: 'gen/widgets/icons.dart',
    code: 'enum Icons { add }\n\nfinal class IconsData {}\n',
  );

  Future<void> test_outsideWidgets() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code: '''
enum TaskFilter { all }

final class TasksState {}
''',
  );
}
