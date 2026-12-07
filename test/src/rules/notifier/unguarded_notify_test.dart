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

import 'package:fiber_app_lints/src/fixes/notifier/add_equality_guard.dart';
import 'package:fiber_app_lints/src/rules/notifier/unguarded_notify.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/provider/provider_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnguardedNotifyTest);
  });
}

@reflectiveTest
final class UnguardedNotifyTest extends ProviderRuleTest {
  @override
  void setUp() {
    rule = UnguardedNotify();
    super.setUp();
  }

  String vm(String members) =>
      '''
import 'package:fiber_app/fiber_app.dart';

class FormViewModel extends ChangeNotifier {
$members
}
''';

  Future<void> test_unguardedSetter() async {
    // Arrange
    final code = vm('''
  String _title = '';
  String get title => _title;
  set title(String value) {
    _title = value;
    notifyListeners();
  }
''');
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'notifyListeners()',
        correctionContains: "'if (_title == value) return;'",
      ),
    ]);

    // Act
    final fixed = await applyFix(AddEqualityGuard.new);

    // Assert
    expect(
      fixed,
      vm('''
  String _title = '';
  String get title => _title;
  set title(String value) {
    if (_title == value) return;
    _title = value;
    notifyListeners();
  }
'''),
    );
  }

  Future<void> test_singleLineSetter_thisNotify() async {
    // Arrange
    final code = vm('''
  int _n = 0;
  set n(int v) { this._n = v; this.notifyListeners(); }
''');
    await assertDiagnostics(code, [
      at(code: code, snippet: 'this.notifyListeners()'),
    ]);

    // Act
    final fixed = await applyFix(AddEqualityGuard.new);

    // Assert
    expect(
      fixed,
      vm('''
  int _n = 0;
  set n(int v) { if (this._n == v) return; this._n = v; this.notifyListeners(); }
'''),
    );
  }

  Future<void> test_nullCheckIsNotAGuard() async {
    // Arrange
    final code = vm('''
  String? _query;
  set query(String? value) {
    if (value == null) return;
    _query = value;
    notifyListeners();
  }
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'notifyListeners()'),
    ]);
  }

  Future<void> test_mixin() async {
    // Arrange
    final code = '''
import 'package:fiber_app/fiber_app.dart';

class Base {}
class SearchViewModel extends Base with ChangeNotifier {
  int _page = 0;
  set page(int value) {
    _page = value;
    notifyListeners();
  }
}
''';

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'notifyListeners()'),
    ]);
  }

  Future<void> test_guards() async {
    // Arrange
    final code = vm('''
  int _a = 0;
  set a(int value) {
    if (_a == value) return;
    _a = value;
    notifyListeners();
  }

  int _b = 0;
  set b(int value) {
    if (value != _b) {
      _b = value;
      notifyListeners();
    }
  }

  List<int> _c = const [];
  set c(List<int> value) {
    if (identical(value, _c)) return;
    _c = value;
    notifyListeners();
  }

  int _d = 0;
  int get d => _d;
  set d(int value) {
    if (value == d) return;
    _d = value;
    notifyListeners();
  }

  int _e = 0;
  set e(int value) {
    if (this._e == value) return;
    this._e = value;
    notifyListeners();
  }
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_guards_sourceForms() async {
    // Arrange
    final code =
        vm('''
  int _f = 0;
  set f(int value) {
    if (this._f == value) return;
    _f = value;
    notifyListeners();
  }

  int _g = 0;
  set g(int value) {
    if (_g == value) return;
    this._g = value;
    notifyListeners();
  }

  int _h = 0;
  int get h => _h;
  set h(int value) {
    if (value == this.h) return;
    _h = value;
    notifyListeners();
  }

  final _box = Box();
  set k(int value) {
    if (_box.value != value) {
      _box.value = value;
      notifyListeners();
    }
  }
''') +
        'class Box {\n  int value = 0;\n}\n';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_nestedFieldGuardedByAnotherMember() async {
    // Arrange
    final code =
        vm('''
  final _box = Box();
  set k(int value) {
    if (_box.other == value) return;
    _box.value = value;
    notifyListeners();
  }
''') +
        'class Box {\n  int value = 0;\n  int other = 0;\n}\n';

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'notifyListeners()'),
    ]);
  }

  Future<void> test_notApplicable() async {
    // Arrange
    final code = '''
import 'package:fiber_app/fiber_app.dart';

class Plain {
  int _x = 0;
  void notifyListeners() {}
  set x(int value) {
    _x = value;
    notifyListeners();
  }
}

class FormViewModel extends ChangeNotifier {
  String _name = '';
  // Transformed value: the comparison is up to the developer.
  set name(String value) {
    _name = value + '!';
    notifyListeners();
  }

  // Compound assignment: always a change.
  int _count = 0;
  set count(int value) {
    _count += value;
    notifyListeners();
  }

  // No notification.
  int _silent = 0;
  set silent(int value) => _silent = value;

  // Not a setter.
  void setTitle(String value) {
    _name = value;
    notifyListeners();
  }

  // Listener registered in a stream subscription: not a setter either.
  FormViewModel(Stream<String> names) {
    names.listen((value) {
      _name = value;
      notifyListeners();
    });
  }
}
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_notifyInHooks() async {
    // Arrange
    const code = '''
import 'package:fiber_app/fiber_app.dart';

final class TitleState {
  String title = '';
  String lifecycle = '';
}

final class TitleViewModel extends ProviderNotifier<TitleState> {
  TitleViewModel() : super(TitleState());

  @override
  void initState(BuildContext context) {
    state.title = 'Orders';
    notifyListeners();
  }

  @override
  void lifeCycle({required BuildContext context, required AppLifecycleState lifecycle}) {
    state.lifecycle = lifecycle.name;
    notifyListeners();
  }
}
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_onlyAComparisonBeforeTheNotifyGuards() async {
    // Arrange
    const code = '''
import 'package:fiber_app/fiber_app.dart';

final class ProviderFilter extends ChangeNotifier {
  String _filter = '';
  String _query = '';

  set filter(String value) {
    _filter = value;
    notifyListeners();
    if (_filter == value) return;
  }

  set query(String value) {
    if (value.length > _query.length) print(value);
    _query = value;
    notifyListeners();
  }
}
''';

    // Assert
    await assertDiagnostics(code, [
      lint(code.indexOf('notifyListeners();'), 'notifyListeners()'.length),
      lint(code.lastIndexOf('notifyListeners();'), 'notifyListeners()'.length),
    ]);
  }
}
