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

import 'package:fiber_app_lints/src/rules/provider/state_service_read.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(StateServiceReadTest);
  });
}

/// The imports, the state and the provider, before the tested extension.
const String _counter = '''
import 'package:fiber_app/fiber_app.dart';
import 'package:services/gen/services.g.dart';

final class CounterState {
  int count = 0;
}

final class CounterProvider extends ProviderNotifier<CounterState> {
  CounterProvider() : super(CounterState());
}

''';

@reflectiveTest
final class StateServiceReadTest extends AppRuleTest {
  @override
  void setUp() {
    rule = StateServiceRead();
    super.setUp();
  }

  Future<void> test_valueInAnExtension() => assertInFile(
    file: 'counter_provider.dart',
    code:
        '''
${_counter}extension CounterStateExtension on CounterState {
  bool get canSync => count > 0 && Services.network.isReachable.value;
}
''',
  );

  Future<void> test_streamInAnExtension() => assertInFile(
    file: 'counter_provider.dart',
    code:
        '''
${_counter}extension CounterStateExtension on CounterState {
  Stream<bool> get reachable => Services.network.isReachable.stream;
}
''',
    at: <String>['Services.network.isReachable.stream'],
  );

  Future<void> test_callInAnExtension() => assertInFile(
    file: 'counter_provider.dart',
    code:
        '''
${_counter}extension on CounterState {
  Future<void> refresh() => Services.network.refresh();
}
''',
    at: <String>['Services.network.refresh()'],
  );

  Future<void> test_prefixedImport() => assertInFile(
    file: 'counter_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';
import 'package:services/gen/services.g.dart' as gen;

final class CounterState {
  int count = 0;
}

final class CounterProvider extends ProviderNotifier<CounterState> {
  CounterProvider() : super(CounterState());
}

extension on CounterState {
  Stream<bool> get reachable => gen.Services.network.isReachable.stream;
}
''',
    at: <String>['gen.Services.network.isReachable.stream'],
  );

  Future<void> test_callOnAValue() => assertInFile(
    file: 'counter_provider.dart',
    code:
        '''
${_counter}extension CounterStateExtension on CounterState {
  String get reachable => Services.network.isReachable.value.toString();
}
''',
  );

  Future<void> test_tearOffOfAService() => assertInFile(
    file: 'counter_provider.dart',
    code:
        '''
${_counter}extension on CounterState {
  Future<void> Function() get refresh => Services.network.refresh;
}
''',
    at: <String>['Services.network.refresh'],
  );

  Future<void> test_cascadeOnAService() => assertInFile(
    file: 'counter_provider.dart',
    code:
        '''
${_counter}extension on CounterState {
  void refresh() => Services.network..refresh();
}
''',
    at: <String>['Services.network..refresh()'],
  );

  Future<void> test_streamInTheState() => assertInFile(
    file: 'counter_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';
import 'package:services/gen/services.g.dart';

final class CounterState {
  final Stream<bool> reachable = Services.network.isReachable.stream;
}

final class CounterProvider extends ProviderNotifier<CounterState> {
  CounterProvider() : super(CounterState());
}
''',
    at: <String>['Services.network.isReachable.stream'],
  );

  Future<void> test_aWholeServiceInTheStateOrAnExtension() => assertInFile(
    file: 'counter_provider.dart',
    code:
        '''
${_counter}extension CounterStateExtension on CounterState {
  TaskServices get tasks => Services.tasks;

  NetworkService get network => Services.network;

  Observed<bool> get reachable => Services.network.isReachable;

  bool get isReachable => Services.network.isReachable.value;
}
''',
    at: <String>[
      '=> ^Services.tasks^;',
      '=> ^Services.network^;',
      '=> ^Services.network.isReachable^;',
    ],
  );

  Future<void> test_aWholeServiceGivenByTheProvider() => assertInFile(
    file: 'counter_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';
import 'package:services/gen/services.g.dart';

final class CounterState {
  int count = 0;
}

final class CounterProvider extends ProviderNotifier<CounterState> {
  final TaskServices _tasks = Services.tasks;

  final NetworkService network = Services.network;

  CounterProvider() : super(CounterState());

  TaskServices get tasks => Services.tasks;

  NetworkService service() {
    return Services.network;
  }

  bool get isReachable => Services.network.isReachable.value;

  void add(String title) => Services.tasks.add(title);

  TaskServices get _private => Services.tasks;

  void use() {
    final local = Services.tasks;
    local.add(_tasks.toString() + _private.toString());
  }
}
''',
    at: <String>[
      'NetworkService network = ^Services.network^;',
      'TaskServices get tasks => ^Services.tasks^;',
      'return ^Services.network^;',
    ],
  );
}
