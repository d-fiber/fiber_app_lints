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

import 'package:fiber_app_lints/src/rules/view/view_without_methods.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ViewWithoutMethodsTest);
  });
}

@reflectiveTest
final class ViewWithoutMethodsTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ViewWithoutMethods();
    super.setUp();
  }

  Future<void> test_onlyBuild() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
final class TasksView {
  const TasksView();

  @override
  String toString() => 'TasksView';
}
''',
  );

  Future<void> test_privateMethod() {
    const code = '''
final class TasksView {
  const TasksView();

  Future<void> save() async {}
}
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['Future<void> ^save^('],
    );
  }

  Future<void> test_staticHelperAndGetter() {
    const code = '''
final class TasksView {
  const TasksView();

  String get title => 'Tasks';

  static String label(int count) => '\$count';
}
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['String get ^title^', 'static String ^label^('],
    );
  }

  Future<void> test_topLevelFunction() {
    const code = '''
String label(int count) => '\$count';
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['String ^label^('],
    );
  }

  Future<void> test_aWidgetOutsideAView() => assertInFile(
    file: 'tasks/widgets/task_tile.dart',
    code: '''
String label(int count) => '\$count';
''',
  );

  Future<void> test_aLocalFunction() {
    const code = '''
final class TasksView {
  const TasksView();

  @override
  String toString() {
    String label() => 'Tasks';
    return label();
  }
}
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['String ^label^()'],
    );
  }

  Future<void> test_extensionsMixinsAndEnums() {
    const code = '''
final class TasksView with Labels {
  const TasksView();
}

mixin Labels {
  String title() => 'Tasks';
}

extension TasksViewActions on TasksView {
  void save() {}
}

extension type const TaskId(String value) {
  bool get isEmpty => value.isEmpty;
}

enum TaskTab {
  all,
  done;

  String get label => name;

  @override
  String toString() => name;
}
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>[
        'String ^title^()',
        'void ^save^()',
        'bool get ^isEmpty^',
        'String get ^label^',
      ],
    );
  }

  Future<void> test_anOverrideOfNothing() async {
    const code = '''
final class TasksView {
  const TasksView();

  @override
  void save() {}
}
''';
    newFile('$testPackageLibPath/tasks/tasks_view.dart', code);
    final resolved = await resolveFile(
      '$testPackageLibPath/tasks/tasks_view.dart',
    );
    expect(
      resolved.diagnostics
          .where(
            (diagnostic) =>
                diagnostic.diagnosticCode == ViewWithoutMethods.code,
          )
          .map((diagnostic) => diagnostic.offset),
      <int>[code.indexOf('save')],
    );
  }

  Future<void> test_aPrefixedOverride() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
import 'dart:core' as core;
import 'dart:core';

final class TasksView {
  const TasksView();

  @core.override
  String toString() => 'TasksView';
}
''',
  );

  Future<void> test_aPartOfAView() {
    newFile(
      '$testPackageLibPath/tasks/tasks_view.dart',
      "part 'tasks_view_helpers.dart';\n",
    );
    const code = '''
part of 'tasks_view.dart';

String label(int count) => '\$count';
''';
    return assertInFile(
      file: 'tasks/tasks_view_helpers.dart',
      code: code,
      at: <String>['String ^label^('],
    );
  }

  Future<void> test_operatorsAndClosuresStay() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
final class TasksView {
  const TasksView();

  @override
  bool operator ==(Object other) => false;

  @override
  int get hashCode => 0;

  Object build() {
    final row = () => 0;
    return row();
  }
}
''',
    at: <String>['Object ^build^()'],
  );
}
