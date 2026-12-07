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

import 'package:fiber_app_lints/src/rules/feature/unused_widget.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnusedWidgetTest);
  });
}

/// The file of a widget of a `widgets/` folder.
const String _tile = 'src/features/tasks/widgets/task_tile.dart';

@reflectiveTest
final class UnusedWidgetTest extends AppRuleTest {
  @override
  void setUp() {
    rule = UnusedWidget();
    super.setUp();
  }

  /// A file with [TaskTile], and [more] after it.
  String tile([String more = '']) => source('''
final class TaskTile extends StatelessWidget {
  const TaskTile();
}
$more''');

  Future<void> test_usedInAView() {
    newFile(
      '$testPackageLibPath/src/features/tasks/tasks_view.dart',
      "import 'widgets/task_tile.dart';\n\nObject build() => const TaskTile();\n",
    );
    return assertInFile(file: _tile, code: tile());
  }

  Future<void> test_usedInAnotherWidget() {
    newFile(
      '$testPackageLibPath/src/features/tasks/widgets/task_list.dart',
      "import 'task_tile.dart';\n\nfinal List<TaskTile> tiles = <TaskTile>[];\n",
    );
    return assertInFile(file: _tile, code: tile());
  }

  Future<void> test_unused() => assertInFile(
    file: _tile,
    code: tile(),
    at: <String>['final class ^TaskTile^ extends'],
  );

  Future<void> test_usedOnlyInItsOwnFile() => assertInFile(
    file: _tile,
    code: tile('\nconst TaskTile first = TaskTile();\n'),
    at: <String>['final class ^TaskTile^ extends'],
  );

  Future<void> test_namedOnlyInACommentOrAString() {
    newFile(
      '$testPackageLibPath/src/features/tasks/tasks_view.dart',
      "// TaskTile is gone.\nconst String name = 'TaskTile';\n",
    );
    return assertInFile(
      file: _tile,
      code: tile(),
      at: <String>['final class ^TaskTile^ extends'],
    );
  }

  Future<void> test_usedOnlyInTests() {
    newFile(
      '$testPackageRootPath/test/task_tile_test.dart',
      "import 'package:test/$_tile';\n\nObject build() => const TaskTile();\n",
    );
    return assertInFile(
      file: _tile,
      code: tile(),
      at: <String>['final class ^TaskTile^ extends'],
    );
  }

  Future<void> test_exported() {
    newFile(
      '$testPackageLibPath/src/features/tasks/widgets.dart',
      "export 'widgets/task_tile.dart';\n",
    );
    return assertInFile(file: _tile, code: tile());
  }

  Future<void> test_privateAndStateClasses() => assertInFile(
    file: _tile,
    code: source('''
final class _Badge extends StatelessWidget {
  const _Badge();
}

final class TaskTileState extends State<StatefulWidget> {}

const Object badge = _Badge();
'''),
  );

  Future<void> test_outsideAWidgetsFolder() =>
      assertInFile(file: 'src/features/tasks/task_tile.dart', code: tile());

  Future<void> test_generatedFile() => assertInFile(
    file: 'src/features/tasks/widgets/task_tile.g.dart',
    code: tile(),
  );

  Future<void> test_usedThroughATypedefOrATearOff() {
    newFile(
      '$testPackageLibPath/src/features/tasks/tasks_view.dart',
      "import 'widgets/task_tile.dart';\n\n"
          'typedef Tile = TaskTile;\n'
          'final Object make = TaskTile.new;\n',
    );
    return assertInFile(file: _tile, code: tile());
  }

  Future<void> test_exportedThroughAPackageUri() {
    newFile(
      '$testPackageLibPath/src/common/widgets.dart',
      "export 'package:test/src/features/tasks/widgets/task_tile.dart';\n",
    );
    return assertInFile(file: _tile, code: tile());
  }

  Future<void> test_anExportOfAnotherFileOfTheSameName() {
    newFile(
      '$testPackageLibPath/src/features/other/widgets/widgets.dart',
      "export 'task_tile.dart';\n",
    );
    newFile(
      '$testPackageLibPath/src/common/widgets.dart',
      "export 'package:test/src/features/other/widgets/task_tile.dart';\n",
    );
    return assertInFile(
      file: _tile,
      code: tile(),
      at: <String>['final class ^TaskTile^ extends'],
    );
  }
}
