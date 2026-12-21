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

import 'package:fiber_app_lints/src/rules/view/view_primitive_parameters.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ViewPrimitiveParametersTest);
  });
}

@reflectiveTest
final class ViewPrimitiveParametersTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ViewPrimitiveParameters();
    super.setUp();
  }

  Future<void> test_primitivesAndEnums() => assertInFile(
    file: 'task/task_view.dart',
    code: source('''
enum TaskTab { details, history }

final class TaskView extends StatelessWidget {
  final String id;
  final int? index;
  final double ratio;
  final num weight;
  final bool isNew;
  final TaskTab tab;

  const TaskView({
    required this.id,
    required this.index,
    required this.ratio,
    required this.weight,
    required this.isNew,
    required this.tab,
  });
}
'''),
  );

  Future<void> test_aModel() {
    final code = source('''
final class Task {}

final class TaskView extends StatelessWidget {
  final Task task;
  final List<String> tags;

  const TaskView({required this.task, required this.tags});
}
''');
    return assertInFile(
      file: 'task/task_view.dart',
      code: code,
      at: <String>['required this.^task^', 'required this.^tags^'],
    );
  }

  Future<void> test_aWidgetOutsideAView() => assertInFile(
    file: 'task/widgets/task_tile.dart',
    code: source('''
final class Task {}

final class TaskTile extends StatelessWidget {
  final Task task;

  const TaskTile({required this.task});
}
'''),
  );

  Future<void> test_aPrivateWidgetOfTheView() => assertInFile(
    file: 'task/task_view.dart',
    code: source('''
final class Task {
  const Task();
}

final class TaskView extends StatelessWidget {
  const TaskView();
}

final class _Row extends StatelessWidget {
  final Task task;

  const _Row({required this.task});
}

const Object row = _Row(task: Task());
'''),
  );

  Future<void> test_aliasesAndGenerics() {
    final code = source('''
typedef TaskId = String;

final class TaskView<T> extends StatelessWidget {
  final TaskId id;
  final T value;

  const TaskView({required this.id, required this.value});
}
''');
    return assertInFile(file: 'task/task_view.dart', code: code, at: <String>['required this.^value^']);
  }

  Future<void> test_theMessageNamesTheType() async {
    await assertInFile(
      file: 'task/task_view.dart',
      code: source('''
final class TaskView extends StatelessWidget {
  final Object owner;

  const TaskView({required this.owner});
}
'''),
      at: <String>['required this.^owner^'],
    );
    expect(result.diagnostics.single.message, "The view receives 'owner', of type Object.");
  }

  Future<void> test_anUnresolvedType() async {
    final code = source('''
final class TaskView extends StatelessWidget {
  final Missing task;

  const TaskView({required this.task});
}
''');
    newFile('$testPackageLibPath/task/task_view.dart', code);
    final resolved = await resolveFile('$testPackageLibPath/task/task_view.dart');
    expect(
      resolved.diagnostics.where((diagnostic) => diagnostic.diagnosticCode == ViewPrimitiveParameters.code),
      isEmpty,
    );
  }

  Future<void> test_aPartOfAView() {
    newFile(
      '$testPackageLibPath/task/task_view.dart',
      "import 'package:material_ui/material_ui.dart';\n\n"
          "part 'task_view_widget.dart';\n",
    );
    const code = '''
part of 'task_view.dart';

final class Task {}

final class TaskView extends StatelessWidget {
  final Task task;

  const TaskView({required this.task});
}
''';
    return assertInFile(file: 'task/task_view_widget.dart', code: code, at: <String>['required this.^task^']);
  }

  Future<void> test_aParameterOfAFactory() {
    final code = source('''
final class Task {
  const Task(this.title);
  final String title;
}

final class TasksView extends StatelessWidget {
  const TasksView._(this.id);

  factory TasksView.of(Task task) => TasksView._(task.title);

  final String id;
}
''');
    return assertInFile(file: 'tasks/tasks_view.dart', code: code, at: <String>['Task ^task^)']);
  }

  Future<void> test_extensionTypesOnAPrimitive() {
    // Arrange
    final code = source('''
final class Task {}

extension type const TaskId(int value) implements int {}

extension type const Slug(String value) {}

extension type const TaskRef(Task task) {}

final class TaskView extends StatelessWidget {
  final TaskId taskId;
  final Slug? slug;
  final TaskRef ref;

  const TaskView({required this.taskId, required this.slug, required this.ref});
}
''');

    // Assert
    return assertInFile(file: 'task/task_view.dart', code: code, at: <String>['required this.^ref^']);
  }
}
