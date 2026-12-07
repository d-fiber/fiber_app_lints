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

import 'package:fiber_app_lints/src/rules/view/unused_view_parameter.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnusedViewParameterTest);
  });
}

@reflectiveTest
final class UnusedViewParameterTest extends AppRuleTest {
  @override
  void setUp() {
    rule = UnusedViewParameter();
    super.setUp();
  }

  Future<void> test_read() => assertInFile(
    file: 'task/task_view.dart',
    code: source('''
final class TaskView extends StatelessWidget {
  final String taskId;

  const TaskView({required this.taskId});

  String build() => taskId;
}
'''),
  );

  Future<void> test_unused() {
    final code = source('''
final class TaskView extends StatelessWidget {
  final String taskId;
  final int index;

  const TaskView({required this.taskId, required this.index});

  String build() => taskId;
}
''');
    return assertInFile(
      file: 'task/task_view.dart',
      code: code,
      at: <String>['required this.^index^'],
    );
  }

  Future<void> test_plainParameter() {
    final code = source('''
final class TaskView extends StatelessWidget {
  final String title;

  TaskView(String id, {required this.title});

  String build() => title;
}
''');
    return assertInFile(
      file: 'task/task_view.dart',
      code: code,
      at: <String>['String ^id^,'],
    );
  }

  Future<void> test_unusedInAWidget() {
    final code = source('''
final class TaskList extends StatelessWidget {
  final List<int> tasks;

  final void Function(int task) onRemove;

  const TaskList({required this.tasks, required this.onRemove});

  int build() => tasks.length;
}
''');
    return assertInFile(
      file: 'tasks/widgets/task_list.dart',
      code: code,
      at: <String>['required this.^onRemove^'],
    );
  }

  Future<void> test_readByTheStateOfAWidget() => assertInFile(
    file: 'tasks/widgets/task_list.dart',
    code: source('''
final class TaskList extends StatelessWidget {
  final int count;

  const TaskList({required this.count});

  _TaskListState createState() => _TaskListState(this);
}

final class _TaskListState {
  final TaskList widget;

  _TaskListState(this.widget);

  int get count => widget.count;
}
'''),
  );

  Future<void> test_readByTheStateOfAView() => assertInFile(
    file: 'task/task_view.dart',
    code: source('''
final class TaskView extends StatefulWidget {
  final String taskId;

  const TaskView({required this.taskId});
}

final class _TaskViewState extends State<TaskView> {
  final TaskView widget;

  _TaskViewState(this.widget);

  void initState() {
    print(widget.taskId);
  }
}
'''),
  );

  Future<void> test_readByAnExtensionOfTheWidget() => assertInFile(
    file: 'tasks/widgets/task_tile.dart',
    code: source('''
final class TaskTile extends StatelessWidget {
  final String title;

  const TaskTile({required this.title});
}

extension on TaskTile {
  String get label => title;
}
'''),
  );

  Future<void> test_readByAFunctionOfTheFile() => assertInFile(
    file: 'tasks/widgets/task_tile.dart',
    code: source('''
final class TaskTile extends StatelessWidget {
  final String title;

  const TaskTile({required this.title});
}

String labelOf(TaskTile tile) => tile.title;
'''),
  );

  Future<void> test_aRedirectingFactory() => assertInFile(
    file: 'tasks/widgets/task_tile.dart',
    code: source('''
abstract class TaskTile extends StatelessWidget {
  const TaskTile();

  const factory TaskTile.of(String title) = _TitleTile;
}

final class _TitleTile extends TaskTile {
  final String title;

  const _TitleTile(this.title);

  String build() => title;
}
'''),
  );

  Future<void> test_aSuperParameter() => assertInFile(
    file: 'tasks/widgets/task_tile.dart',
    code: source('''
abstract class Tile extends StatelessWidget {
  final String title;

  const Tile({required this.title});

  String build() => title;
}

final class TaskTile extends Tile {
  const TaskTile({required super.title});
}
'''),
  );

  Future<void> test_aClassThatIsNotAWidget() => assertInFile(
    file: 'tasks/widgets/chart.dart',
    code: '''
final class ChartPoint {
  final double x;

  const ChartPoint({required this.x});
}
''',
  );

  Future<void> test_unusedInAPrivateWidgetOfANestedFolder() {
    final code = source('''
final class _Badge extends StatelessWidget {
  final int count;

  const _Badge({required this.count});
}

Widget badge() => const _Badge(count: 1);
''');
    return assertInFile(
      file: 'tasks/widgets/tiles/badge.dart',
      code: code,
      at: <String>['required this.^count^'],
    );
  }

  Future<void> test_namedByACallerOfTheFile() {
    final code = source('''
final class Tile extends StatelessWidget {
  final String title;

  Tile({String? id, required this.title});

  String build() => title;
}

Widget tile() => Tile(id: 'a', title: 'b');
''');
    return assertInFile(
      file: 'tasks/widgets/tile.dart',
      code: code,
      at: <String>['String? ^id^,'],
    );
  }

  Future<void> test_outsideAViewOrAWidget() => assertInFile(
    file: 'shell/boot.dart',
    code: source('''
final class Boot extends StatelessWidget {
  final int index;

  const Boot({required this.index});
}
'''),
  );

  Future<void> test_readInAnotherPartOrAnInitializer() {
    newFile('$testPackageLibPath/tasks/tasks_view_body.dart', '''
part of 'tasks_view.dart';

String sectionOf(TasksView view) => view.section;
''');
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: '''
import 'package:flutter/widgets.dart';

part 'tasks_view_body.dart';

final class TasksView extends StatelessWidget {
  final String section;
  final String label;

  TasksView({required this.section, required String title})
    : label = title,
      assert(section.length > 0);
}
''',
    );
  }
}
