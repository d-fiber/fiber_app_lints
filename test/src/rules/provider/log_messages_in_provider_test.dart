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

import 'package:fiber_app_lints/src/analysis/project/app_only_rule.dart';
import 'package:fiber_app_lints/src/rules/provider/log_messages_in_provider.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(LogMessagesInProviderTest);
  });
}

/// The folder of the feature of the tests.
const String _tasks = 'src/features/tasks';

/// A group of log messages.
const String _taskLogs = '''
@LogMessages(tag: 'tasks')
abstract final class TaskLogs {
  @InfoLog('Done tasks shown.')
  void doneShown();
}
''';

/// The file of the provider of the feature, its group at the top.
const String _provider =
    '''
import 'package:fiber_app/fiber_app.dart';

$_taskLogs
final class TasksState {
  bool showDone = false;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''';

@reflectiveTest
final class LogMessagesInProviderTest extends AppRuleTest {
  @override
  void setUp() {
    rule = AppOnlyRule(LogMessagesInProvider());
    super.setUp();
  }

  Future<void> test_inAView() async {
    // Arrange
    newFile('$testPackageLibPath/$_tasks/tasks_provider.dart', _provider);
    // Act
    await assertInFile(
      file: '$_tasks/tasks_view.dart',
      code: source('''
import 'package:fiber_app/fiber_app.dart';

$_taskLogs
final class TasksView extends StatelessWidget {
  const TasksView();
}
'''),
      at: <String>['abstract final class ^TaskLogs^'],
    );

    // Assert
    expect(
      result.diagnostics.single.correctionMessage,
      'Declare the log messages of the app in the file of its provider, '
      "above its state: move 'TaskLogs' to tasks_provider.dart.",
    );
  }

  Future<void> test_inAWidget() async {
    // Arrange
    newFile('$testPackageLibPath/$_tasks/tasks_provider.dart', _provider);

    // Assert
    await assertInFile(
      file: '$_tasks/widgets/task_row.dart',
      code: source('''
import 'package:fiber_app/fiber_app.dart';

$_taskLogs
final class TaskRow extends StatelessWidget {
  const TaskRow();
}
'''),
      at: <String>['abstract final class ^TaskLogs^'],
    );
    expect(
      result.diagnostics.single.correctionMessage,
      endsWith("move 'TaskLogs' to tasks_provider.dart."),
    );
  }

  Future<void> test_inAStateOfItsOwnFile() async {
    // Act
    await assertInFile(
      file: '$_tasks/tasks_state.dart',
      code:
          '''
import 'package:fiber_app/fiber_app.dart';

$_taskLogs
final class TasksState {
  bool showDone = false;
}
''',
      at: <String>['abstract final class ^TaskLogs^'],
    );

    // Assert
    expect(
      result.diagnostics.single.correctionMessage,
      endsWith("move 'TaskLogs' to the file of the provider that writes them."),
    );
  }

  Future<void> test_everyGroupOfAHelper() => assertInFile(
    file: 'src/common/task_logs.dart',
    code:
        '''
import 'package:fiber_app/fiber_app.dart';

$_taskLogs
@LogMessages(tag: 'sync')
abstract final class SyncLogs {
  @InfoLog('Sync asked.')
  void asked();
}
''',
    at: <String>['abstract final class ^TaskLogs^', 'class ^SyncLogs^'],
  );

  Future<void> test_inAProvider() =>
      assertInFile(file: '$_tasks/tasks_provider.dart', code: _provider);

  Future<void> test_aClassWithoutTheAnnotation() => assertInFile(
    file: '$_tasks/tasks_view.dart',
    code: 'abstract final class TaskLogs {}\n',
  );

  Future<void> test_aGeneratedFile() => assertInFile(
    file: '$_tasks/tasks_view.g.dart',
    code: "import 'package:fiber_app/fiber_app.dart';\n\n$_taskLogs",
  );

  Future<void> test_aTest() async {
    // Arrange
    final file = newFile(
      '$testPackageRootPath/test/tasks/task_logs.dart',
      "import 'package:fiber_app/fiber_app.dart';\n\n$_taskLogs",
    );

    // Assert
    await assertDiagnosticsInFile(file.path, []);
  }

  Future<void> test_aPackageWithoutFiberApp() {
    // Arrange
    dependOnFiberApp(false);

    // Assert
    return assertInFile(
      file: '$_tasks/tasks_view.dart',
      code: "import 'package:fiber_app/fiber_app.dart';\n\n$_taskLogs",
    );
  }
}
