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

import 'package:fiber_app_lints/src/rules/architecture/events_in_app.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(EventsInAppTest);
  });
}

/// The events of fiber_services, reduced to what the tests name.
const String _events = '''
import 'dart:async';

final class Event {
  final String name;

  const Event(this.name);
}

final class EventsWriter {
  const EventsWriter();
}

abstract class EventStream<T extends Object> extends Stream<T> {
  const EventStream();
}
''';

/// The events a services package declares, and their generated members.
const String _payments = '''
import 'package:fiber_services/fiber_services.dart';

final class PaymentSucceeded {
  const PaymentSucceeded();
}

extension PaymentsEventsExtension on EventsWriter {
  EventStream<PaymentSucceeded> get paymentSucceeded => throw UnimplementedError();
}
''';

/// The fakes a services package writes for its tests.
const String _fakes = '''
abstract final class FakeEvents {
  static int get sent => 0;
}
''';

@reflectiveTest
final class EventsInAppTest extends AppRuleTest {
  @override
  void setUp() {
    newPackage('fiber_services')
      ..addFile('lib/src/events/events.dart', _events)
      ..addFile('lib/fiber_services.dart', "export 'src/events/events.dart';\n");
    newPackage('services')
      ..addFile('lib/gen/events/payments/payment_service.dart', _payments)
      ..addFile('lib/gen/fakes.g.dart', _fakes)
      ..addFile('lib/services.dart', 'final class CartService {}\n');
    rule = EventsInApp();
    super.setUp();
  }

  Future<void> test_listen() async {
    // Arrange
    const code = '''
import 'package:fiber_services/fiber_services.dart';
import 'package:services/gen/events/payments/payment_service.dart';

void follow(EventsWriter events) => events.paymentSucceeded.listen((_) {});
''';

    // Assert
    await assertDiagnostics(code, [
      lint(code.indexOf("'package:services/gen"), "'package:services/gen/events/payments/payment_service.dart'".length),
      lint(code.indexOf('EventsWriter'), 'EventsWriter'.length),
      lint(code.indexOf('listen'), 'listen'.length),
    ]);
  }

  Future<void> test_eventDeclaredInTheApp() async {
    // Arrange
    const code = '''
import 'package:fiber_services/fiber_services.dart';

@Event('cart_opened')
final class CartOpened {
  const CartOpened();
}
''';

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf('Event('), 'Event'.length)]);
  }

  Future<void> test_services() async {
    // Arrange
    const code = '''
import 'package:services/services.dart';

CartService? cart;
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_fakeEvents() async {
    // Arrange
    const code = '''
import 'package:services/gen/fakes.g.dart';

/// Counts what [FakeEvents] sent.
int sent() => FakeEvents.sent;
''';

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf('FakeEvents.'), 'FakeEvents'.length)]);
  }

  Future<void> test_testFile() async {
    // Arrange
    final file = newFile(
      '$testPackageRootPath/test/payments_test.dart',
      "import 'package:services/gen/fakes.g.dart';\n\nint sent() => FakeEvents.sent;\n",
    );

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }
}
