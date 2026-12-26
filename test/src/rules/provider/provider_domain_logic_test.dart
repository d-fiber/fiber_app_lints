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

import 'package:fiber_app_lints/src/rules/provider/provider_domain_logic.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() => defineReflectiveSuite(() => defineReflectiveTests(ProviderDomainLogicTest));

/// A services package with a location service, its model in its own
/// folder, and a payment service.
const String _position = '''
final class Position {
  final double latitude;
  final double longitude;

  const Position({required this.latitude, required this.longitude});
}
''';

const String _services = '''
import 'src/location/location_service.dart';
import 'src/payments/payment_service.dart';

export 'models/location/position.dart';

abstract final class Services {
  static final LocationServices location = LocationServices();
  static final PaymentServices payments = PaymentServices();
}

final class LocationServices {
  final LocationService location = LocationService();
}

final class PaymentServices {
  final PaymentService payment = PaymentService();
}
''';

const String _locationService = '''
import '../../models/location/position.dart';

final class LocationService {
  Position? get position => null;
}
''';

const String _paymentService = '''
final class PaymentService {
  Future<void> pay(int cents) async {}
}
''';

@reflectiveTest
final class ProviderDomainLogicTest extends AppRuleTest {
  static const String _file = 'src/features/shop/checkout/checkout_provider.dart';

  @override
  void setUp() {
    rule = ProviderDomainLogic();
    newFile('/package/services/lib/models/location/position.dart', _position);
    newFile('/package/services/lib/src/location/location_service.dart', _locationService);
    newFile('/package/services/lib/src/payments/payment_service.dart', _paymentService);
    newFile(
      '/package/services/lib/domain.dart',
      "export 'src/location/location_service.dart';\n"
          "export 'src/payments/payment_service.dart';\n"
          "export 'services_domain.dart';\n",
    );
    newFile('/package/services/lib/services_domain.dart', _services);
    super.setUp();
  }

  String _provider({required String members, String top = ''}) =>
      "${members.contains('math.') ? "import 'dart:math' as math;\n\n" : ''}"
      "import 'package:fiber_app/mobile.dart';\n"
      "import 'package:services/domain.dart';\n"
      '\n'
      '$top'
      'final class CheckoutState {}\n'
      '\n'
      'final class CheckoutProvider extends ProviderNotifier<CheckoutState> {\n'
      '  final _location = Services.location.location;\n'
      '  final _payment = Services.payments.payment;\n'
      '\n'
      '  CheckoutProvider() : super(CheckoutState());\n'
      '\n'
      '$members'
      '}\n';

  Future<void> test_luhnChecksum() {
    // Arrange
    final code = _provider(
      members: '''
  bool _isLuhnValid(String digits) {
    var sum = 0;
    for (var index = 0; index < digits.length; index++) {
      var digit = int.tryParse(digits[digits.length - 1 - index]) ?? 0;
      if (index.isOdd) {
        digit *= 2;
        if (digit > 9) digit -= 9;
      }
      sum += digit;
    }
    return sum % 10 == 0;
  }
''',
    );

    // Assert
    return assertDiagnosticsInFile(newFile('$testPackageLibPath/$_file', code).path, [
      lint(
        code.indexOf('_isLuhnValid'),
        '_isLuhnValid'.length,
        correctionContains: 'the service that owns it, LocationService or PaymentService',
      ),
    ]);
  }

  Future<void> test_emailPattern() {
    // Arrange
    final code = _provider(
      members: r'''
  bool isEmail(String text) => text.contains(RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$'));
''',
    );

    // Assert
    return assertInFile(file: _file, code: code, at: <String>['bool ^isEmail^']);
  }

  Future<void> test_haversineCopiedFromTheService() {
    // Arrange
    final code = _provider(
      members: '''
  double metersBetween(Position from, Position to) {
    final a = math.sin(to.latitude - from.latitude) * math.sin(to.latitude - from.latitude) + math.cos(from.latitude);
    return 2 * 6371000 * math.sqrt(a);
  }
''',
    );

    // Assert
    return assertDiagnosticsInFile(newFile('$testPackageLibPath/$_file', code).path, [
      lint(code.indexOf('metersBetween'), 'metersBetween'.length, correctionContains: 'a method of LocationService,'),
    ]);
  }

  Future<void> test_deliveryFee() {
    // Arrange
    final code = _provider(
      members: '''
  int feeOf(int totalCents) => totalCents >= _freeShippingFromCents ? 0 : 499;
''',
      top: 'const int _freeShippingFromCents = 5000;\n\n',
    );

    // Assert
    return assertInFile(file: _file, code: code, at: <String>['int ^feeOf^']);
  }

  Future<void> test_otherLoopsAndDeclarations() {
    // Arrange
    final code = _provider(
      members: '''
  int ignored() => 0;
''',
      top: '''
const Money _deliveryFee = Money(499);

int digitSum(int value) {
  var sum = 0;
  var rest = value;
  while (rest > 0) {
    sum += rest % 10;
    rest ~/= 10;
  }
  return sum % 9;
}

enum Speed {
  standard,
  express;

  int feeOf(Money total) => total.minorUnits > _deliveryFee.minorUnits ? 0 : 499;
}

mixin Checks {
  int check(int value) {
    var sum = 0;
    var rest = value;
    do {
      sum *= 3;
      rest -= 1;
    } while (rest > 0);
    return sum % 7;
  }
}

extension on int {
  bool get isEven2 => this % 2 == 0;
}

''',
    );

    // Assert
    return assertInFile(file: _file, code: code, at: <String>['int ^digitSum^', 'int ^check^']);
  }

  Future<void> test_presentation() {
    // Arrange
    final code = _provider(
      members: r'''
  List<double> ratios(List<int> samples, int peak) => samples.map((sample) => peak == 0 ? 0.0 : sample / peak).toList();

  int words(String text) => text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length;

  int next(int expanded) => math.min(expanded + 1, _depth);

  int total(List<int> prices) {
    var sum = 0;
    for (final price in prices) {
      sum += price;
    }
    return sum;
  }

  double radians(double degrees) => degrees * math.pi / 180;
''',
      top: 'const int _depth = 4;\n\n',
    );

    // Assert
    return assertInFile(file: _file, code: code);
  }

  Future<void> test_outsideAProvider() {
    // Arrange
    final code = _provider(
      members: r'''
  bool isEmail(String text) => text.contains(RegExp(r'^[^@]+@[^@]+$'));
''',
    );

    // Assert
    return assertInFile(file: 'src/common/extensions/email.dart', code: code);
  }
}
