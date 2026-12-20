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
import 'package:fiber_app_lints/src/rules/provider/provider_depends_on_provider.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ProviderDependsOnProviderTest);
  });
}

@reflectiveTest
final class ProviderDependsOnProviderTest extends AppRuleTest {
  static const String _dashboard =
      "import 'package:fiber_app/fiber_app.dart';\n"
      '\n'
      'final class DashboardState {}\n'
      '\n'
      'final class DashboardProvider extends ProviderNotifier<DashboardState> {\n'
      '  DashboardProvider() : super(DashboardState());\n'
      '}\n';

  static const String _cacheMeter =
      "import 'package:fiber_app/fiber_app.dart';\n"
      '\n'
      "import '../dashboard/dashboard_provider.dart';\n"
      '\n'
      'final class CacheMeterState {}\n'
      '\n'
      'final class CacheMeterProvider extends ProviderNotifier<CacheMeterState> {\n'
      '  CacheMeterProvider(DashboardProvider dashboard) : super(CacheMeterState());\n'
      '}\n';

  @override
  void setUp() {
    rule = ProviderDependsOnProvider();
    super.setUp();
    newFile('$testPackageLibPath/src/features/lab/dashboard/dashboard_provider.dart', _dashboard);
  }

  Future<void> test_viewCreatesTheProviderOfAnotherFeature() {
    // Arrange
    newFile('$testPackageLibPath/src/features/lab/cache_meter/cache_meter_provider.dart', _cacheMeter);
    const code = '''
import '../dashboard/dashboard_provider.dart';
import 'cache_meter_provider.dart';

final class CacheMeterView {
  Object build() => CacheMeterProvider(DashboardProvider());
}
''';

    // Assert
    return assertInFile(
      file: 'src/features/lab/cache_meter/cache_meter_view.dart',
      code: code,
      at: <String>['(^DashboardProvider()^)'],
    );
  }

  Future<void> test_providerCreatesAnotherProvider() {
    // Arrange
    const code = '''
import 'package:fiber_app/fiber_app.dart';

import '../dashboard/dashboard_provider.dart';

final class CacheMeterState {}

final class CacheMeterProvider extends ProviderNotifier<CacheMeterState> {
  final DashboardProvider _dashboard = DashboardProvider();

  CacheMeterProvider() : super(CacheMeterState());
}
''';

    // Assert
    return assertInFile(
      file: 'src/features/lab/cache_meter/cache_meter_provider.dart',
      code: code,
      at: <String>['= ^DashboardProvider()^;'],
    );
  }

  Future<void> test_providerReceivesAnotherProvider() {
    // Arrange
    newFile('$testPackageLibPath/src/features/lab/cache_meter/cache_meter_provider.dart', _cacheMeter);
    const code = '''
import '../dashboard/dashboard_provider.dart';
import 'cache_meter_provider.dart';

final class CacheMeterView {
  Object create(DashboardProvider read) => CacheMeterProvider(read);
}
''';

    // Assert
    return assertInFile(file: 'src/features/lab/cache_meter/cache_meter_view.dart', code: code);
  }

  Future<void> test_viewCreatesItsOwnProvider() {
    // Arrange
    const code = '''
import 'dashboard_provider.dart';

final class DashboardView {
  Object create() => DashboardProvider();
}
''';

    // Assert
    return assertInFile(file: 'src/features/lab/dashboard/dashboard_view.dart', code: code);
  }

  Future<void> test_mainCreatesAProvider() {
    // Arrange
    const code = '''
import 'src/features/lab/dashboard/dashboard_provider.dart';

Object create() => DashboardProvider();
''';

    // Assert
    return assertInFile(file: 'main.dart', code: code);
  }
}
