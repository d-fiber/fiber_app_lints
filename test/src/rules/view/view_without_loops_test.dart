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

import 'package:fiber_app_lints/src/rules/view/view_without_loops.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ViewWithoutLoopsTest);
  });
}

@reflectiveTest
final class ViewWithoutLoopsTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ViewWithoutLoops();
    super.setUp();
  }

  Future<void> test_loopsInAView() {
    const code = '''
int build(List<int> counts) {
  var index = 0;
  while (index < counts.length) {
    index++;
  }
  do {
    index--;
  } while (index > 0);
  for (final count in counts) {
    index += count;
  }
  return <int>[for (final count in counts) count].length + index;
}
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>[
        '^while^ (index <',
        '^do^ {',
        '^for^ (final count in counts) {',
        '^for^ (final count in counts) count',
      ],
    );
  }

  Future<void> test_ifAndSwitchStayInAView() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
List<int> build(Object value, List<int> counts, String? error) {
  if (error != null) {
    return <int>[];
  }
  if (value case final int count) {
    return <int>[count];
  }
  switch (value) {
    case String():
      return <int>[0];
  }
  return <int>[
    if (counts.isEmpty) 0,
    switch (counts.length) { 0 => 0, _ => 1 },
    counts.isEmpty ? 0 : 1,
  ];
}
''',
  );

  Future<void> test_loopsInAWidget() => assertInFile(
    file: 'tasks/widgets/task_list.dart',
    code: '''
List<int> build(List<int> counts) => <int>[for (final count in counts) count];
''',
  );

  Future<void> test_aPartOfAView() {
    newFile(
      '$testPackageLibPath/tasks/tasks_view.dart',
      "part 'tasks_view_body.dart';\n",
    );
    const code = '''
part of 'tasks_view.dart';

List<int> build(List<int> counts) => <int>[for (final count in counts) count];
''';
    return assertInFile(
      file: 'tasks/tasks_view_body.dart',
      code: code,
      at: <String>['^for^ (final count'],
    );
  }

  Future<void> test_anAwaitFor() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
Future<int> count(Stream<int> values) async {
  var total = 0;
  await for (final value in values) {
    total += value;
  }
  return total;
}
''',
    at: <String>['await ^for^ (final value'],
  );

  Future<void> test_aFileThatOnlyEndsWithView() => assertInFile(
    file: 'tasks/overview.dart',
    code: '''
List<int> numbers(List<int> values) => [for (final value in values) value];
''',
  );

  Future<void> test_loopsInDisguise() {
    const code = '''
List<int> build(List<int> counts, Set<int> seen) {
  counts.forEach((count) {});
  final total = counts.fold<int>(0, (sum, count) => sum + count);
  return <int>[
    ...counts.map((count) => count * 2),
    ...seen.where((count) => count > total),
    ...counts.expand((count) => <int>[count]),
    ...List<int>.generate(3, (index) => index),
    ...List.generate(2, (index) => index),
  ];
}
''';
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: code,
      at: <String>[
        'counts.^forEach^(',
        'counts.^fold^<int>',
        'counts.^map^(',
        'seen.^where^(',
        'counts.^expand^(',
        '...^List<int>.generate^(3',
        '...^List.generate^(2',
      ],
    );
  }

  Future<void> test_namesThatAreNotLoops() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
final class Box {
  int map(int value) => value;
}

final class List2 {
  static List<int> generate(int length) => <int>[];
}

int build(Box box, Map<String, int> totals, List<int> counts) =>
    box.map(1) + List2.generate(1).length + counts.length + totals.length;
''',
  );

  Future<void> test_loopsInDisguiseInAWidget() => assertInFile(
    file: 'tasks/widgets/task_list.dart',
    code: '''
List<int> build(List<int> counts) => counts.map((count) => count).toList();
''',
  );
}
