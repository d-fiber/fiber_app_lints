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

import 'package:fiber_app_lints/src/rules/provider/simple_provider_state.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(SimpleProviderStateTest);
  });
}

/// [state], then its provider `CounterProvider`.
String _counter(String state) =>
    '''
import 'package:fiber_app/fiber_app.dart';

$state
final class CounterProvider extends ProviderNotifier<CounterState> {
  CounterProvider() : super(CounterState(step: 1));
}
''';

@reflectiveTest
final class SimpleProviderStateTest extends AppRuleTest {
  @override
  void setUp() {
    rule = SimpleProviderState();
    super.setUp();
  }

  Future<void> test_simpleState() => assertInFile(
    file: 'counter_provider.dart',
    code: _counter('''
final class CounterState {
  CounterState({required this.step});

  final int step;
  int count = 0;
  String? error;
}
'''),
  );

  Future<void> test_constructorFieldNotFinal() => assertInFile(
    file: 'counter_provider.dart',
    code: _counter('''
final class CounterState {
  CounterState({required this.step});

  int step;
}
'''),
    at: <String>['int ^step'],
  );

  Future<void> test_constructorFieldChangedByTheProvider() => assertInFile(
    file: 'counter_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class CounterState {
  CounterState({required this.step});

  int step;
}

final class CounterProvider extends ProviderNotifier<CounterState> {
  CounterProvider() : super(CounterState(step: 1));

  void double() => state.step *= 2;
}
''',
  );

  Future<void> test_privateConstructorField() => assertInFile(
    file: 'counter_provider.dart',
    code: _counter('''
final class CounterState {
  CounterState({required int step}) : _step = step;

  final int _step;
}

extension CounterStateExtension on CounterState {
  int get next => _step + 1;
}
'''),
  );

  Future<void> test_valueInPlaceFinal() => assertInFile(
    file: 'counter_provider.dart',
    code: _counter('''
final class CounterState {
  CounterState({required this.step});

  final int step;
  final int count = 0;
}
'''),
    at: <String>['count'],
  );

  Future<void> test_getterInTheState() => assertInFile(
    file: 'counter_provider.dart',
    code: _counter('''
final class CounterState {
  CounterState({required this.step});

  final int step;
  int count = 0;

  bool get isEmpty => count == 0;
}
'''),
    at: <String>['isEmpty'],
  );

  Future<void> test_constructorFieldChangedInAPart() {
    newFile('$testPackageLibPath/counter_steps.dart', '''
part of 'counter_provider.dart';

extension on CounterProvider {
  void double() => state.step *= 2;
}
''');
    return assertInFile(
      file: 'counter_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

part 'counter_steps.dart';

final class CounterState {
  CounterState({required this.step});

  int step;
}

final class CounterProvider extends ProviderNotifier<CounterState> {
  CounterProvider() : super(CounterState(step: 1));
}
''',
    );
  }

  Future<void> test_constructorFieldChangedInACascade() => assertInFile(
    file: 'counter_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class CounterState {
  CounterState({required this.step});

  int step;
}

final class CounterProvider extends ProviderNotifier<CounterState> {
  CounterProvider() : super(CounterState(step: 1));

  void reset() => state..step = 1;
}
''',
  );

  Future<void> test_aControllerStaysFinal() => assertInFile(
    file: 'counter_provider.dart',
    code:
        """
import 'package:flutter/widgets.dart';
${_counter('''
final class CounterState {
  final int step;

  final TextEditingController title = TextEditingController();

  final FocusNode focus = FocusNode();

  CounterState({required this.step});
}

''')}""",
  );

  Future<void> test_aCollectionStaysFinal() => assertInFile(
    file: 'counter_provider.dart',
    code: _counter('''
final class CounterState {
  final int step;

  final List<int> items = <int>[];

  final Set<String> tags = {};

  final Map<String, int> totals = <String, int>{};

  final names = <String>[];

  final Iterable<int> seen = const <int>[];

  CounterState({required this.step});
}

'''),
    at: <String>['^seen^ ='],
  );
}
