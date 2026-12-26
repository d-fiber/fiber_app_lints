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

import 'package:fiber_app_lints/src/fixes/provider/remove_notify.dart';
import 'package:fiber_app_lints/src/rules/provider/notify_in_dispose.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() => defineReflectiveSuite(() => defineReflectiveTests(NotifyInDisposeTest));

@reflectiveTest
final class NotifyInDisposeTest extends AppRuleTest {
  static const String _file = 'timer/timer_provider.dart';

  @override
  void setUp() {
    rule = NotifyInDispose();
    super.setUp();
  }

  /// A provider whose class holds [body].
  String _provider(String body) =>
      '''
import 'package:fiber_app/mobile.dart';

final class TimerState {
  bool isRunning = false;
}

final class TimerProvider extends ProviderNotifier<TimerState> {
  TimerProvider() : super(TimerState());

$body
}
''';

  Future<void> _assert({required String body, List<String> at = const <String>[]}) =>
      assertInFile(file: _file, code: _provider(body), at: at);

  Future<void> test_beforeSuperDispose() => _assert(
    body: '''
  @override
  void dispose() {
    state.isRunning = false;
    notifyListeners();
    super.dispose();
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_afterSuperDispose() => _assert(
    body: '''
  @override
  void dispose() {
    super.dispose();
    notifyListeners();
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_throughAHelper() => _assert(
    body: '''
  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _stop() {
    state.isRunning = false;
    notifyListeners();
  }
''',
    at: <String>['_stop()'],
  );

  Future<void> test_noNotify() => _assert(
    body: '''
  @override
  void dispose() {
    state.isRunning = false;
    super.dispose();
  }
''',
  );

  Future<void> test_aHelperThatDoesNotNotify() => _assert(
    body: '''
  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _stop() => state.isRunning = false;
''',
  );

  Future<void> test_aNotifyInAnotherMethod() => _assert(
    body: '''
  void stop() {
    state.isRunning = false;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
''',
  );

  Future<void> test_fixRemovesTheNotify() async {
    // Arrange
    final code = _provider('''
  @override
  void dispose() {
    state.isRunning = false;
    notifyListeners();
    super.dispose();
  }
''');
    await assertInFile(file: _file, code: code, at: <String>['notifyListeners()']);

    // Act
    final files = await EditorFix(result).apply(factory: RemoveNotify.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], code.replaceFirst('    notifyListeners();\n', ''));
  }

  Future<void> test_noFixForAHelper() async {
    // Arrange
    final code = _provider('''
  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _stop() {
    state.isRunning = false;
    notifyListeners();
  }
''');
    await assertInFile(file: _file, code: code, at: <String>['_stop()']);

    // Act
    final files = await EditorFix(result).apply(factory: RemoveNotify.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }
}
