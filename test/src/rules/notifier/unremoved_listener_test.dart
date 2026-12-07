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

import 'package:fiber_app_lints/src/rules/notifier/unremoved_listener.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/provider/provider_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnremovedListenerTest);
  });
}

@reflectiveTest
final class UnremovedListenerTest extends ProviderRuleTest {
  @override
  void setUp() {
    rule = UnremovedListener();
    super.setUp();
  }

  String notifier(String members) =>
      '''
import 'package:fiber_app/fiber_app.dart';

class Form {
  String name = '';
}

final class ProviderForm extends ProviderNotifier<Form> {
  ProviderForm(this.shared) : super(Form());

  final ValueNotifier<int> shared;
  final controller = TextEditingController();

  void _onChanged() => notifyListeners();
$members
}
''';

  Future<void> test_noDispose() async {
    // Arrange
    final code = notifier('''
  void start() {
    shared.addListener(_onChanged);
  }
''');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'shared.addListener(_onChanged)',
        correctionContains: "'shared.removeListener(_onChanged)'",
      ),
    ]);
  }

  Future<void> test_disposeRemovesAnotherCallback() async {
    // Arrange
    final code = notifier('''
  void _other() {}
  void start() {
    shared.addListener(_onChanged);
  }

  @override
  void dispose() {
    shared.removeListener(_other);
    super.dispose();
  }
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'shared.addListener(_onChanged)'),
    ]);
  }

  Future<void> test_closureCannotBeRemoved() async {
    // Arrange
    final code = notifier('''
  void start() {
    shared.addListener(() => notifyListeners());
  }

  @override
  void dispose() {
    shared.removeListener(() => notifyListeners());
    super.dispose();
  }
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'shared.addListener(() => notifyListeners())'),
    ]);
  }

  Future<void> test_removedInDispose() async {
    // Arrange
    final code = notifier('''
  void start() {
    shared.addListener(_onChanged);
    this.controller.addListener(this._onChanged);
    addListener(_onChanged);
    this.addListener(_onChanged);
  }

  @override
  void dispose() {
    this.shared.removeListener(this._onChanged);
    controller.removeListener(_onChanged);
    super.dispose();
  }
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_removalOutsideDisposeDoesNotCount() async {
    // Arrange
    final code = notifier('''
  void start() {
    shared.addListener(_onChanged);
    controller.addListener(_onChanged);
  }

  void stop() {
    shared.removeListener(_onChanged);
  }

  @override
  void dispose() {
    void detach() => controller.removeListener(_onChanged);
    detach();
    super.dispose();
  }
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'shared.addListener(_onChanged)'),
    ]);
  }

  Future<void> test_eachNotifierUsesItsOwnDispose() async {
    // Arrange
    const code = '''
import 'package:fiber_app/fiber_app.dart';

final class Removing extends ProviderNotifier<int> {
  Removing(this.shared) : super(0) {
    shared.addListener(_onChanged);
    shared.addListener(_onOther);
  }

  final ValueNotifier<int> shared;

  void _onChanged() => notifyListeners();
  void _onOther() => notifyListeners();

  @override
  void dispose() {
    shared.removeListener(_onChanged);
    shared.removeListener(_onOther);
    super.dispose();
  }
}

final class Keeping extends ProviderNotifier<int> {
  Keeping(this.shared) : super(0) {
    shared.addListener(_onChanged);
    shared.addListener(_onOther);
  }

  final ValueNotifier<int> shared;

  void _onChanged() => notifyListeners();
  void _onOther() => notifyListeners();
}
''';

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'shared.addListener(_onChanged)', occurrence: 1),
      at(code: code, snippet: 'shared.addListener(_onOther)', occurrence: 1),
    ]);
  }

  Future<void> test_notApplicable() async {
    // Arrange
    final code = '''
import 'package:fiber_app/fiber_app.dart';

class Vm extends ChangeNotifier {
  Vm(ValueNotifier<int> n) {
    n.addListener(notifyListeners);
  }
}

final class P extends ProviderNotifier<int> {
  P() : super(0);
  static void attach(ValueNotifier<int> n) {
    n.addListener(() {});
  }
}
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_removedByAHelperOfDispose() async {
    // Arrange
    const code = '''
import 'package:fiber_app/fiber_app.dart';

final class ProviderClock extends ProviderNotifier<int> {
  ProviderClock(this.zone, this.other) : super(0) {
    zone.addListener(_onZone);
    other.addListener(_onZone);
  }

  final ValueNotifier<String> zone;
  final ValueNotifier<String> other;

  void _onZone() {}

  void _stop() => _stopZone();

  void _stopZone() {
    zone.removeListener(_onZone);
    _stop();
  }

  @override
  void dispose() {
    this._stop();
    super.dispose();
  }
}
''';

    // Assert
    await assertDiagnostics(code, [
      lint(
        code.indexOf('other.addListener'),
        'other.addListener(_onZone)'.length,
      ),
    ]);
  }
}
