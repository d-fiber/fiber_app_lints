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

import 'package:fiber_app_lints/src/rules/view/stateless_view.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(StatelessViewTest);
  });
}

@reflectiveTest
final class StatelessViewTest extends AppRuleTest {
  @override
  void setUp() {
    rule = StatelessView();
    super.setUp();
  }

  Future<void> test_stateless() => assertInFile(
    file: 'counter_view.dart',
    code: source('''
final class CounterView extends StatelessWidget {
  const CounterView();
}
'''),
  );

  Future<void> test_stateful() => assertInFile(
    file: 'counter_view.dart',
    code: source('''
final class CounterView extends StatefulWidget {
  const CounterView();
}

final class _Button extends StatefulWidget {
  const _Button();
}
'''),
    at: <String>['final class ^CounterView', 'final class ^_Button'],
  );

  Future<void> test_throughATypedefAndABaseClass() => assertInFile(
    file: 'counter_view.dart',
    code: source('''
typedef Stateful = StatefulWidget;

abstract class _Base extends Stateful {
  const _Base();
}

final class CounterView extends _Base {
  const CounterView();
}
'''),
    at: <String>['class ^_Base', 'final class ^CounterView'],
  );

  Future<void> test_aStatefulBuilder() {
    final code = source('''
Widget build() => StatefulBuilder(builder: (context, setState) => build());
''');
    return assertInFile(
      file: 'counter_view.dart',
      code: code,
      at: <String>['=> ^StatefulBuilder^('],
    );
  }

  Future<void> test_aStatefulBuilderOutsideAView() => assertInFile(
    file: 'widgets/counter_tile.dart',
    code: source('''
Widget build() => StatefulBuilder(builder: (context, setState) => build());
'''),
  );

  Future<void> test_statefulOutsideAView() => assertInFile(
    file: 'counter_tile.dart',
    code: source('''
final class CounterTile extends StatefulWidget {
  const CounterTile();
}
'''),
  );

  Future<void> test_aPartOfAView() {
    newFile(
      '$testPackageLibPath/counter_view.dart',
      "import 'package:flutter/material.dart';\n\npart 'counter_body.dart';\n",
    );
    const code = '''
part of 'counter_view.dart';

Widget build() => StatefulBuilder(builder: (context, setState) => build());
''';
    return assertInFile(
      file: 'counter_body.dart',
      code: code,
      at: <String>['=> ^StatefulBuilder^('],
    );
  }
}
