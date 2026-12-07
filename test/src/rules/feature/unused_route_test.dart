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

import 'package:fiber_app_lints/src/rules/feature/unused_route.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnusedRouteTest);
  });
  test('the route follows the folders of the view', () {
    expect(
      UnusedRoute.routeOf(
        path: 'lib/src/features/tasks/add_task/add_task_view.dart',
        name: 'addTask',
      ),
      <String>['tasks', 'addTask'],
    );
    expect(
      UnusedRoute.routeOf(
        path: 'lib/src/features/settings/settings_view.dart',
        name: 'settings',
      ),
      <String>['settings'],
    );
    expect(
      UnusedRoute.routeOf(
        path: 'lib/src/features/shop/shop_view.dart',
        name: 'cart',
      ),
      <String>['shop', 'cart'],
    );
  });
}

const String _view = 'src/features/tasks/add_task/add_task_view.dart';

const String _provider = 'src/features/tasks/tasks/tasks_provider.dart';

@reflectiveTest
final class UnusedRouteTest extends AppRuleTest {
  @override
  void setUp() {
    rule = UnusedRoute();
    super.setUp();
  }

  /// The view `AddTaskView`, annotated with [annotation].
  String view([String annotation = "name: 'addTask'"]) => source('''
import 'package:fiber_app/fiber_app.dart';

@NavigatorView($annotation)
final class AddTaskView extends StatelessWidget {
  const AddTaskView();
}
''');

  void opener(String code) => newFile('$testPackageLibPath/$_provider', code);

  Future<void> test_openedByAProvider() {
    opener(
      'void open(dynamic context) => context.navigator.tasks.addTask();\n',
    );
    return assertInFile(file: _view, code: view());
  }

  Future<void> test_openedOnSeveralLines() {
    opener(
      'void open(dynamic context) => context.navigator\n'
      '    .replace\n'
      '    .tasks\n'
      '    .addTask();\n',
    );
    return assertInFile(file: _view, code: view());
  }

  Future<void> test_openedByReset() {
    opener(
      'void open(dynamic context) => context.navigator.reset.tasks.addTask();\n',
    );
    return assertInFile(file: _view, code: view());
  }

  Future<void> test_itsLocation() {
    opener('final Object where = AppLocations.tasks.addTask();\n');
    return assertInFile(file: _view, code: view());
  }

  Future<void> test_neverOpened() => assertInFile(
    file: _view,
    code: view(),
    at: <String>['final class ^AddTaskView^ extends'],
  );

  Future<void> test_anotherRouteOnly() {
    opener(
      'void open(dynamic context) {\n'
      '  context.navigator.tasks.addTaskLater();\n'
      '  context.navigator.addTask();\n'
      '  provider.addTask();\n'
      '}\n',
    );
    return assertInFile(
      file: _view,
      code: view(),
      at: <String>['final class ^AddTaskView^ extends'],
    );
  }

  Future<void> test_inACommentOrAString() {
    opener(
      '// context.navigator.tasks.addTask();\n'
      "const String help = 'context.navigator.tasks.addTask()';\n",
    );
    return assertInFile(
      file: _view,
      code: view(),
      at: <String>['final class ^AddTaskView^ extends'],
    );
  }

  Future<void> test_theGeneratedRoutesAreNotAUse() {
    newFile(
      '$testPackageLibPath/gen/app_routes.g.dart',
      'void open(dynamic navigator) => navigator.tasks.addTask();\n',
    );
    return assertInFile(
      file: _view,
      code: view(),
      at: <String>['final class ^AddTaskView^ extends'],
    );
  }

  Future<void> test_theInitialView() =>
      assertInFile(file: _view, code: view("name: 'addTask', initial: true"));

  Future<void> test_theMainViewOfItsFolder() {
    opener('void open(dynamic context) => context.navigator.settings();\n');
    return assertInFile(
      file: 'src/features/settings/settings_view.dart',
      code: source('''
import 'package:fiber_app/fiber_app.dart';

@NavigatorView(name: 'settings')
final class SettingsView extends StatelessWidget {
  const SettingsView();
}
'''),
    );
  }

  Future<void> test_aViewWithoutAnnotation() => assertInFile(
    file: _view,
    code: source('''
final class AddTaskView extends StatelessWidget {
  const AddTaskView();
}
'''),
  );

  Future<void> test_aWidgetIsNotAView() => assertInFile(
    file: 'src/features/tasks/widgets/task_tile.dart',
    code: source('''
import 'package:fiber_app/fiber_app.dart';

@NavigatorView(name: 'taskTile')
final class TaskTile extends StatelessWidget {
  const TaskTile();
}
'''),
  );
}
