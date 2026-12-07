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

import 'package:fiber_app_lints/src/rules/provider/provider_member_order.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ProviderMemberOrderTest);
  });
}

@reflectiveTest
final class ProviderMemberOrderTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ProviderMemberOrder();
    super.setUp();
  }

  Future<void> test_inOrder() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class TasksState {
  int count = 0;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  final int _step = 1;

  TasksProvider() : super(TasksState());

  @override
  String toString() => 'TasksProvider';

  int get step => _step;

  void add() => _add();

  void _add() {}
}
''',
  );

  Future<void> test_outOfOrder() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';

final class TasksState {
  int count = 0;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

  void _add() {}

  void add() => _add();

  @override
  String toString() => 'TasksProvider';

  int get step => 1;
}
''';
    return assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: code,
      at: <String>['void ^add^()', 'String ^toString^()', 'int get ^step^'],
    );
  }

  Future<void> test_hookWithoutAnnotationOrThroughAPrefix() {
    const code = '''
import 'dart:core' as core;
import 'dart:core';

import 'package:fiber_app/fiber_app.dart';

final class TasksState {
  int count = 0;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

  void notifyListeners() {}

  @core.override
  String toString() => 'TasksProvider';

  int get step => 1;

  static TasksProvider create() => TasksProvider();

  void add() {}

  @core.override
  int get hashCode => 0;
}
''';
    return assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: code,
      at: <String>['int get ^hashCode^'],
    );
  }

  Future<void> test_constructorsOutOfOrder() async {
    const code = '''
import 'package:fiber_app/fiber_app.dart';

final class TasksState {
  int count = 0;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

  void add() {}

  TasksProvider.empty() : super(TasksState());

  factory TasksProvider.create() => TasksProvider();
}
''';
    await assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: code,
      at: <String>['^TasksProvider.empty^()', '^TasksProvider.create^()'],
    );
    expect(
      result.diagnostics.first.message,
      "'TasksProvider.empty' is a constructor, written after a public method.",
    );
  }

  Future<void> test_anAbstractProvider() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class TasksState {}

abstract class BaseProvider extends ProviderNotifier<TasksState> {
  BaseProvider() : super(TasksState());

  void add() {}

  int count = 0;
}
''',
    at: <String>['int ^count^ = 0;'],
  );

  Future<void> test_aSetterIsNamedInTheMessage() async {
    await assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

final class TasksState {}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

  void add() {}

  set limit(int value) {}
}
''',
      at: <String>['set ^limit^('],
    );
    expect(
      result.diagnostics.single.message,
      "'limit' is a public getter or setter, written after a public method.",
    );
  }
}
