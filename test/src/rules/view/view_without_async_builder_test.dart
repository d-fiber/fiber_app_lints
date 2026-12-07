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

import 'package:fiber_app_lints/src/rules/view/view_without_async_builder.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ViewWithoutAsyncBuilderTest);
  });
}

@reflectiveTest
final class ViewWithoutAsyncBuilderTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ViewWithoutAsyncBuilder();
    super.setUp();
  }

  Future<void> test_streamBuilderInAView() {
    final code = source('''
Widget build(Stream<int> counts) => StreamBuilder<int>(stream: counts);
''');
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['=> ^StreamBuilder<int>^('],
    );
  }

  Future<void> test_futureBuilderInAWidget() {
    final code = source('''
Widget build(Future<int> count) => FutureBuilder<int>(future: count);
''');
    return assertInFile(
      file: 'tasks/widgets/task_tile.dart',
      code: code,
      at: <String>['=> ^FutureBuilder<int>^('],
    );
  }

  Future<void> test_outsideTheScreens() => assertInFile(
    file: 'shell/boot.dart',
    code: source('''
Widget build(Future<int> count) => FutureBuilder<int>(future: count);
'''),
  );

  Future<void> test_throughAnAliasOrASubclass() {
    final code = source('''
typedef Waiter<T> = FutureBuilder<T>;

final class CountBuilder extends StreamBuilder<int> {
  const CountBuilder({required super.stream});
}

Widget wait(Future<int> count) => Waiter<int>(future: count);

Widget follow(Stream<int> counts) => CountBuilder(stream: counts);
''');
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['=> ^Waiter<int>^(', '=> ^CountBuilder^('],
    );
  }

  Future<void> test_aPrefixedImport() {
    const code = '''
import 'package:flutter/widgets.dart' as flutter;

flutter.Widget build(Stream<int> counts) =>
    flutter.StreamBuilder<int>(stream: counts);
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['^flutter.StreamBuilder<int>^('],
    );
  }

  Future<void> test_aTearOff() {
    final code = source('''
final Object create = StreamBuilder<int>.new;
''');
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>['= ^StreamBuilder<int>^.new'],
    );
  }

  Future<void> test_aPartOfAView() {
    newFile(
      '$testPackageLibPath/tasks/tasks_view.dart',
      "import 'package:flutter/material.dart';\n\n"
          "part 'tasks_view_body.dart';\n",
    );
    const code = '''
part of 'tasks_view.dart';

Widget build(Stream<int> counts) => StreamBuilder<int>(stream: counts);
''';
    return assertInFile(
      file: 'tasks/tasks_view_body.dart',
      code: code,
      at: <String>['=> ^StreamBuilder<int>^('],
    );
  }
}
