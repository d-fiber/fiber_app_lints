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

import 'package:fiber_app_lints/src/rules/view/view_naming.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ViewNamingTest);
  });
}

@reflectiveTest
final class ViewNamingTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ViewNaming();
    super.setUp();
  }

  Future<void> test_namedAfterTheFile() => assertInFile(
    file: 'add_task_view.dart',
    code: source('''
final class AddTaskView extends StatelessWidget {
  const AddTaskView();
}

final class _Field extends StatelessWidget {
  const _Field();
}
'''),
  );

  Future<void> test_anotherName() => assertInFile(
    file: 'add_task_view.dart',
    code: source('''
final class AddTaskPage extends StatelessWidget {
  const AddTaskPage();
}
'''),
    at: <String>['final class ^AddTaskPage'],
  );

  Future<void> test_aViewOutsideAViewFile() => assertInFile(
    file: 'add_task.dart',
    code: source('''
final class AddTaskView extends StatelessWidget {
  const AddTaskView();
}
'''),
    at: <String>['final class ^AddTaskView'],
  );

  Future<void> test_aWidgetOutsideAViewFile() => assertInFile(
    file: 'task_tile.dart',
    code: source('''
final class TaskTile extends StatelessWidget {
  const TaskTile();
}
'''),
  );

  Future<void> test_aViewNameInAWidgetsFolder() => assertInFile(
    file: 'tasks/widgets/task_list.dart',
    code: source('''
final class TaskListView extends StatelessWidget {
  const TaskListView();
}
'''),
  );

  Future<void> test_aViewFileNameInAWidgetsFolder() => assertInFile(
    file: 'tasks/widgets/task_list_view.dart',
    code: source('''
final class TaskList extends StatelessWidget {
  const TaskList();
}
'''),
  );

  Future<void> test_notAWidget() => assertInFile(
    file: 'add_task_view.dart',
    code: 'final class AddTaskModel {}\n',
  );

  Future<void> test_aViewOutsideAViewFileIsTold() async {
    await assertInFile(
      file: 'tasks/task_grid.dart',
      code: source('''
final class TaskGridView extends StatelessWidget {
  const TaskGridView();
}
'''),
      at: <String>['final class ^TaskGridView'],
    );
    expect(
      result.diagnostics.single.correctionMessage,
      'Rename the file to task_grid_view.dart when it is a screen; when it '
      "is a part of one, rename it to 'TaskGrid'.",
    );
  }

  Future<void> test_anAcronym() async {
    await assertInFile(
      file: 'help/html.dart',
      code: source('''
final class HTMLView extends StatelessWidget {
  const HTMLView();
}
'''),
      at: <String>['final class ^HTMLView'],
    );
    expect(
      result.diagnostics.single.correctionMessage,
      "Rename the file to html_view.dart and the view to 'HtmlView' when it "
      "is a screen; when it is a part of one, rename it to 'HTML'.",
    );
  }

  Future<void> test_aGenericViewAndAMixin() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: source('''
mixin Tracked on StatelessWidget {}

final class TasksView<T> extends StatelessWidget with Tracked {
  const TasksView();
}
'''),
  );

  Future<void> test_aGeneratedFile() => assertInFile(
    file: 'tasks/tasks.g.dart',
    code: source('''
final class TasksView extends StatelessWidget {
  const TasksView();
}
'''),
  );
}
