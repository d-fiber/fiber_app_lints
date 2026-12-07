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

import 'package:fiber_app_lints/src/fixes/notifier/add_store.dart';
import 'package:fiber_app_lints/src/rules/notifier/unstored_subscription.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/provider/provider_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnstoredSubscriptionTest);
  });
}

@reflectiveTest
final class UnstoredSubscriptionTest extends ProviderRuleTest {
  @override
  void setUp() {
    rule = UnstoredSubscription();
    super.setUp();
  }

  /// A `ProviderNotifier` subclass with [members].
  String notifier(String members) =>
      '''
import 'dart:async';

import 'package:fiber_app/fiber_app.dart';

class Counter {
  int value = 0;
}

final class ProviderCounter extends ProviderNotifier<Counter> {
  ProviderCounter(this.ticks) : super(Counter());

  final Stream<int> ticks;
  final Ticks evenTicks = Ticks();

  void onTick(int value) {
    state.value = value;
    notifyListeners();
  }
$members
}

/// A Stream subclass.
abstract class Ticks extends Stream<int> {
  factory Ticks() => throw 0;
}

/// Not a Stream.
class Bus {
  void listen(void Function(int) f) {}
}
''';

  /// Expects one diagnostic, on the [occurrence]-th `listen` of [code].
  Future<void> expectOne({required String code, int occurrence = 0}) async {
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'listen',
        occurrence: occurrence,
        messageContainsAll: ['never cancelled', 'after its page is closed'],
        correctionContains: '.store(this)',
      ),
    ]);
  }

  Future<void> test_constructorBody() async {
    // Arrange
    final code = notifier('''
  ProviderCounter.start(this.ticks) : super(Counter()) {
    ticks.listen(onTick);
  }
''');
    await expectOne(code: code);

    // Act
    final fixed = await applyFix(AddStore.new);

    // Assert
    expect(
      fixed,
      notifier('''
  ProviderCounter.start(this.ticks) : super(Counter()) {
    ticks.listen(onTick).store(this);
  }
'''),
    );
  }

  Future<void> test_chainedOperators_multiline() async {
    // Arrange
    final code = notifier('''
  void start() {
    ticks
        .handleError((Object e) {})
        .handleError((Object e) {})
        .listen((t) {
          state.value = t;
          notifyListeners();
        });
  }
''');
    await expectOne(code: code);

    // Act
    final fixed = await applyFix(AddStore.new);

    // Assert
    expect(
      fixed,
      notifier('''
  void start() {
    ticks
        .handleError((Object e) {})
        .handleError((Object e) {})
        .listen((t) {
          state.value = t;
          notifyListeners();
        })
        .store(this);
  }
'''),
    );
  }

  Future<void> test_streamSubclassAndGetter() async {
    // Arrange
    final code = notifier('''
  Stream<int> get evens => ticks.handleError((Object e) {});
  void start() {
    evenTicks.listen(onTick);
    evens.listen(onTick);
  }
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'listen', occurrence: 0),
      at(code: code, snippet: 'listen', occurrence: 1),
    ]);
  }

  Future<void> test_nestedClosure() async {
    // Arrange
    final code = notifier('''
  void start() {
    Future.delayed(Duration.zero, () {
      [1, 2].forEach((_) {
        ticks.listen(onTick);
      });
    });
  }
''');
    await expectOne(code: code);

    // Act
    final fixed = await applyFix(AddStore.new);

    // Assert
    expect(
      fixed,
      notifier('''
  void start() {
    Future.delayed(Duration.zero, () {
      [1, 2].forEach((_) {
        ticks.listen(onTick).store(this);
      });
    });
  }
'''),
    );
  }

  Future<void> test_cascadeWithoutStore() async {
    // Arrange
    final code = notifier('''
  void start() {
    ticks.listen(onTick)..onError((Object e) {});
  }
''');
    await expectOne(code: code);

    // Act
    final fixed = await applyFix(AddStore.new);

    // Assert
    expect(
      fixed,
      notifier('''
  void start() {
    ticks.listen(onTick)..onError((Object e) {})..store(this);
  }
'''),
    );
  }

  Future<void> test_cascadeMultiline() async {
    // Arrange
    final code = notifier('''
  void start() {
    ticks.listen(onTick)
      ..onError((Object e) {})
      ..onDone(() {});
  }
''');
    await expectOne(code: code);

    // Act
    final fixed = await applyFix(AddStore.new);

    // Assert
    expect(
      fixed,
      notifier('''
  void start() {
    ticks.listen(onTick)
      ..onError((Object e) {})
      ..onDone(() {})
      ..store(this);
  }
'''),
    );
  }

  Future<void> test_voidMethodChained() async {
    // Arrange
    final code = notifier('''
  void start() {
    ticks.listen(onTick).onDone(() {});
  }
''');
    await expectOne(code: code);

    // Act
    final fixed = await applyFix(AddStore.new);

    // Assert
    expect(
      fixed,
      notifier('''
  void start() {
    ticks.listen(onTick)..onDone(() {})..store(this);
  }
'''),
    );
  }

  Future<void> test_listenAsCascadeSection() async {
    // Arrange
    final code = notifier('''
  void start() {
    ticks..listen(onTick);
  }
''');
    await expectOne(code: code);

    // Act
    final fixed = await applyFix(AddStore.new);

    // Assert
    expect(
      fixed,
      notifier('''
  void start() {
    ticks..listen(onTick).store(this);
  }
'''),
    );
  }

  Future<void> test_parenthesized() async {
    // Arrange
    final code = notifier('''
  void start() {
    (ticks.listen(onTick));
  }
''');
    await expectOne(code: code);

    // Act
    final fixed = await applyFix(AddStore.new);

    // Assert
    expect(
      fixed,
      notifier('''
  void start() {
    (ticks.listen(onTick)).store(this);
  }
'''),
    );
  }

  Future<void> test_voidArrowMethod() async {
    // Arrange
    final code = notifier('''
  void start() => ticks.listen(onTick);
''');
    await expectOne(code: code);

    // Act
    final fixed = await applyFix(AddStore.new);

    // Assert
    expect(
      fixed,
      notifier('''
  void start() => ticks.listen(onTick).store(this);
'''),
    );
  }

  Future<void> test_arrowClosurePassedToVoidCallback() async {
    // Arrange
    final code = notifier('''
  void later(void Function() action) {}
  void start() {
    later(() => ticks.listen(onTick));
    Timer.run(() => ticks.listen(onTick));
  }
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'listen', occurrence: 0),
      at(code: code, snippet: 'listen', occurrence: 1),
    ]);
  }

  Future<void> test_nullAware() async {
    // Arrange
    final code = notifier('''
  Stream<int>? maybe;
  void start() {
    maybe?.listen(onTick);
  }
''');
    await expectOne(code: code);

    // Act
    final fixed = await applyFix(AddStore.new);

    // Assert
    expect(
      fixed,
      notifier('''
  Stream<int>? maybe;
  void start() {
    maybe?.listen(onTick).store(this);
  }
'''),
    );
  }

  Future<void> test_indirectSubclassAndMixin() async {
    // Arrange
    final code = '''
import 'package:fiber_app/fiber_app.dart';

abstract class ProviderBase<T> extends ProviderNotifier<T> {
  ProviderBase(super.state);
}

final class ProviderTicks extends ProviderBase<int> {
  ProviderTicks(Stream<int> ticks) : super(0) {
    ticks.listen((_) => notifyListeners());
  }
}

mixin Ticking on ProviderNotifier<int> {
  void tick(Stream<int> ticks) {
    ticks.listen((_) => notifyListeners());
  }
}
''';

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'listen', occurrence: 0),
      at(code: code, snippet: 'listen', occurrence: 1),
    ]);
  }

  Future<void> test_lateFieldInitializerClosure() async {
    // Arrange
    final code = notifier('''
  late final void Function() start = () {
    ticks.listen(onTick);
  };
''');
    await expectOne(code: code);

    // Act
    final fixed = await applyFix(AddStore.new);

    // Assert
    expect(
      fixed,
      notifier('''
  late final void Function() start = () {
    ticks.listen(onTick).store(this);
  };
'''),
    );
  }

  Future<void> test_noFixWithoutThis_inConstructorInitializer() async {
    // Arrange
    final code = notifier('''
  Object? unused;
  ProviderCounter.init(this.ticks)
      : unused = (() {
          ticks.listen((_) {});
        })(),
        super(Counter());
''');
    await expectOne(code: code);

    // Act
    final fixed = await applyAssist(producer: AddStore.new, snippet: 'listen');

    // Assert
    expect(
      result.diagnostics.single.diagnosticCode.lowerCaseName,
      'unstored_subscription',
    );
    expect(
      fixed,
      isNull,
      reason: '`this` cannot be used in a constructor initializer',
    );
  }

  Future<void> test_stored() async {
    // Arrange
    final code = notifier('''
  void start() {
    ticks.listen(onTick).store(this);
    ticks.handleError((Object e) {}).listen(onTick).store(this);
    ticks.listen(onTick)..onError((Object e) {})..store(this);
    ticks.listen(onTick)
      ..store(this)
      ..onDone(() {});
    (ticks.listen(onTick)).store(this);
    ticks..listen(onTick).store(this);
    Future.microtask(() {
      ticks.listen(onTick).store(this);
    });
  }

  void start2() => ticks.listen(onTick).store(this);
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_usedAsValue() async {
    // Arrange
    final code = notifier('''
  StreamSubscription<int>? _sub;
  late final StreamSubscription<int> _late = ticks.listen(onTick);
  final List<StreamSubscription<int>> _subs = [];

  void start() {
    _sub = ticks.listen(onTick);
    final local = ticks.listen(onTick);
    _subs.add(ticks.listen(onTick));
    final cascaded = ticks.listen(onTick)..onError((Object e) {});
    unawaited(ticks.listen(onTick).cancel());
    keep(ticks.listen(onTick));
    print([local, cascaded, _late]);
  }

  Future<void> waitAll() => ticks.listen(onTick).asFuture<void>();

  StreamSubscription<int> subscribe() {
    return ticks.listen(onTick);
  }

  StreamSubscription<int> subscribeArrow() => ticks.listen(onTick);

  StreamSubscription<int> get subscription => ticks.listen(onTick);

  void keep(StreamSubscription<int> s) {}

  void factoryOfSubscriptions() {
    final make = () => ticks.listen(onTick);
    // Inferred return type (not void): documented false negative.
    unawaited(Future.microtask(() => ticks.listen(onTick)));
    keep(make());
  }

  @override
  void dispose() {
    _sub?.cancel();
    _late.cancel();
    super.dispose();
  }
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_staticMembersAndFactory() async {
    // Arrange
    final code = notifier('''
  static void watchAll(Stream<int> s) {
    s.listen((_) {});
  }

  static final Object? _x = (() {
    Stream<int>.value(0).listen((_) {});
  })();

  factory ProviderCounter.fromStream(Stream<int> s) {
    s.listen((_) {});
    return ProviderCounter(s);
  }
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_notAProviderNotifier() async {
    // Arrange
    final code = '''
import 'package:fiber_app/fiber_app.dart';

class Plain {
  Plain(Stream<int> s) {
    s.listen((_) {});
  }
}

class Vm extends ChangeNotifier {
  Vm(Stream<int> s) {
    s.listen((_) => notifyListeners());
  }
}

void topLevel(Stream<int> s) {
  s.listen((_) {});
}

extension on ProviderNotifier<int> {
  void tick(Stream<int> s) {
    s.listen((_) {});
  }
}
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_listenOnNonStream() async {
    // Arrange
    final code = notifier('''
  final bus = Bus();
  void start() {
    bus.listen(onTick);
    listen(onTick);
    ticks.first;
  }

  void listen(void Function(int) f) {}
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_localNeverRead() async {
    // Arrange
    final code = notifier('''
  void follow() {
    final subscription = ticks.listen(onTick);
  }

  StreamSubscription<int>? kept;

  void keep() {
    final subscription = ticks.listen(onTick);
    kept = subscription;
  }
''');

    // Act
    await assertDiagnostics(code, [
      lint(code.indexOf('listen(onTick);'), 'listen'.length),
    ]);
    final fixed = await applyFix(AddStore.new);

    // Assert
    expect(
      fixed,
      contains('  void follow() {\n    ticks.listen(onTick).store(this);\n  }'),
    );
  }
}
