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

import 'package:fiber_app_lints/src/rules/view/navigation_in_widget.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NavigationInWidgetTest);
  });
}

@reflectiveTest
final class NavigationInWidgetTest extends AppRuleTest {
  @override
  void setUp() {
    rule = NavigationInWidget();
    super.setUp();
  }

  void _routes() => newFile(
    '$testPackageLibPath/gen/app_routes.g.dart',
    source('''
final class AppNavigator {
  void settings() {}
}

extension AppRouterContextExtension on BuildContext {
  AppNavigator get navigator => AppNavigator();
}
'''),
  );

  Future<void> test_aWidgetNavigates() {
    _routes();
    final code = source('''
import '../../gen/app_routes.g.dart';

void open(BuildContext context) => context.navigator.settings();
''');
    return assertInFile(
      file: 'tasks/widgets/task_tile.dart',
      code: code,
      at: <String>['=> ^context.navigator^.'],
    );
  }

  Future<void> test_throughALocalVariable() {
    _routes();
    final code = source('''
import '../../gen/app_routes.g.dart';

void open(BuildContext context) {
  final screens = context.navigator;
  screens.settings();
}
''');
    return assertInFile(
      file: 'tasks/widgets/task_tile.dart',
      code: code,
      at: <String>['= ^context.navigator^;'],
    );
  }

  Future<void> test_throughAnExtensionOfTheWidget() {
    _routes();
    final code = source('''
import '../../gen/app_routes.g.dart';

extension on BuildContext {
  AppNavigator get screens => navigator;
}
''');
    return assertInFile(
      file: 'tasks/widgets/task_tile.dart',
      code: code,
      at: <String>['=> ^navigator^;'],
    );
  }

  Future<void> test_throughAnExplicitExtension() {
    _routes();
    final code = source('''
import '../../gen/app_routes.g.dart';

void open(BuildContext context) =>
    AppRouterContextExtension(context).navigator.settings();
''');
    return assertInFile(
      file: 'tasks/widgets/task_tile.dart',
      code: code,
      at: <String>['^AppRouterContextExtension(context).navigator^.'],
    );
  }

  Future<void> test_throughAPrefixedImport() {
    _routes();
    final code = source('''
import '../../gen/app_routes.g.dart' as routes;

void open(BuildContext context) =>
    routes.AppRouterContextExtension(context).navigator.settings();
''');
    return assertInFile(
      file: 'tasks/widgets/task_tile.dart',
      code: code,
      at: <String>['^routes.AppRouterContextExtension(context).navigator^.'],
    );
  }

  Future<void> test_aWidgetOfANestedFolder() {
    _routes();
    final code = source('''
import '../../../gen/app_routes.g.dart';

void open(BuildContext context) => context.navigator.settings();
''');
    return assertInFile(
      file: 'tasks/widgets/tiles/task_tile.dart',
      code: code,
      at: <String>['=> ^context.navigator^.'],
    );
  }

  Future<void> test_aFieldNamedNavigator() => assertInFile(
    file: 'tasks/widgets/task_tile.dart',
    code: source('''
final class TaskTile extends StatelessWidget {
  final Object navigator;

  const TaskTile({required this.navigator});

  Object read(TaskTile tile) => tile.navigator;
}
'''),
  );

  Future<void> test_theProviderNavigates() {
    _routes();
    return assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: source('''
import '../gen/app_routes.g.dart';

void open(BuildContext context) => context.navigator.settings();
'''),
    );
  }
}
