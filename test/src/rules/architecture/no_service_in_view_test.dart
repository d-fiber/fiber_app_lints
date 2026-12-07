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

import 'package:fiber_app_lints/src/rules/architecture/no_service_in_view.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoServiceInViewTest);
  });
}

/// The imports of the tested views.
const String _imports = '''
import 'package:flutter/widgets.dart';
import 'package:services/gen/services.g.dart';

''';

@reflectiveTest
final class NoServiceInViewTest extends AppRuleTest {
  @override
  void setUp() {
    rule = NoServiceInView();
    super.setUp();
  }

  Future<void> test_widget() async {
    // Arrange
    const code =
        '''
${_imports}class TasksView extends StatelessWidget {
  const TasksView();

  void add() => Services.tasks.add('Buy bread');
}
''';

    // Assert
    await assertDiagnostics(code, [
      lint(code.indexOf('Services.'), 'Services'.length),
    ]);
  }

  Future<void> test_stateOfAWidget() async {
    // Arrange
    const code =
        '''
${_imports}class TasksState extends State<Widget> {
  void add() => Services.tasks.add('Buy bread');
}
''';

    // Assert
    await assertDiagnostics(code, [
      lint(code.indexOf('Services.'), 'Services'.length),
    ]);
  }

  Future<void> test_serviceGivenToTheProvider() async {
    // Arrange
    const code =
        '''
${_imports}class TasksProvider {
  TasksProvider(this.tasks);

  final TaskServices tasks;
}

class TasksView extends StatelessWidget {
  const TasksView();

  TasksProvider create() => TasksProvider(Services.tasks);
}
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_serviceGivenToAWidget() async {
    // Arrange
    const code =
        '''
${_imports}class TaskList extends StatelessWidget {
  const TaskList(this.tasks);

  final TaskServices tasks;
}

class TasksView extends StatelessWidget {
  const TasksView();

  TaskList list() => TaskList(Services.tasks);
}
''';

    // Assert
    await assertDiagnostics(code, [
      lint(code.indexOf('Services.'), 'Services'.length),
    ]);
  }

  Future<void> test_provider() async {
    // Arrange
    const code = '''
import 'package:services/gen/services.g.dart';

class TasksProvider {
  void add() => Services.tasks.add('Buy bread');
}
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_otherClassNamedServices() async {
    // Arrange
    const code = '''
import 'package:flutter/widgets.dart';

abstract final class Services {
  static void add() {}
}

class TasksView extends StatelessWidget {
  const TasksView();

  void add() => Services.add();
}
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_mixinAndExtensionOfAView() async {
    // Arrange
    const code =
        '''
${_imports}class TasksView extends StatelessWidget {
  const TasksView();
}

mixin Adding on State<Widget> {
  void add() => Services.tasks.add('Buy bread');
}

extension TasksViewExtension on TasksView {
  void refresh() => Services.network.refresh();
}
''';

    // Assert
    await assertDiagnostics(code, [
      lint(code.indexOf('Services.tasks'), 'Services'.length),
      lint(
        code.indexOf('Services.network'),
        'Services'.length,
        messageContainsAll: ['The view TasksView '],
      ),
    ]);
  }

  Future<void> test_aliasOfServices() async {
    // Arrange
    const code =
        '''
${_imports}typedef All = Services;

class TasksView extends StatelessWidget {
  const TasksView();

  void add() => All.tasks.add('Buy bread');
}
''';

    // Assert
    await assertDiagnostics(code, [
      lint(code.indexOf('All.tasks'), 'All'.length),
    ]);
  }

  Future<void> test_prefixedServicesGivenToTheProvider() async {
    // Arrange
    const code = '''
import 'package:flutter/widgets.dart';
import 'package:services/gen/services.g.dart' as gen;

class TasksProvider {
  TasksProvider(this.tasks);

  final gen.TaskServices tasks;
}

class TasksView extends StatelessWidget {
  const TasksView();

  TasksProvider create() => TasksProvider(gen.Services.tasks);
  void add() => gen.Services.tasks.add('Buy bread');
}
''';

    // Assert
    await assertDiagnostics(code, [
      lint(code.lastIndexOf('Services.tasks'), 'Services'.length),
    ]);
  }

  Future<void> test_codeOfAScreenOutsideAWidget() {
    const code =
        '''
${_imports}void add() => Services.tasks.add('Buy bread');

extension on BuildContext {
  void refresh() => Services.network.refresh();
}
''';
    return assertInFile(
      file: 'tasks/widgets/add_button.dart',
      code: code,
      at: <String>['=> ^Services^.tasks', '=> ^Services^.network'],
    );
  }

  Future<void> test_codeOutsideAScreen() => assertInFile(
    file: 'common/online.dart',
    code: '''
import 'package:services/gen/services.g.dart';

bool get online => Services.network.isReachable.value;
''',
  );
}
