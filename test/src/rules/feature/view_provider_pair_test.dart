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

import 'package:fiber_app_lints/src/rules/feature/view_provider_pair.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ViewProviderPairTest);
  });
}

@reflectiveTest
final class ViewProviderPairTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ViewProviderPair();
    super.setUp();
  }

  Future<void> test_aViewWithItsProvider() {
    // Arrange
    newFile(
      '$testPackageLibPath/settings/settings_provider.dart',
      'final class SettingsProvider {}\n',
    );

    // Assert
    return assertInFile(
      file: 'settings/settings_view.dart',
      code: 'final class SettingsView {}\n',
    );
  }

  Future<void> test_aViewAlone() => assertInFile(
    file: 'settings/settings_view.dart',
    code: 'final class SettingsView {}\n',
    at: <String>['final class ^SettingsView'],
  );

  Future<void> test_aProviderWithAnotherView() {
    // Arrange
    newFile(
      '$testPackageLibPath/settings/settings_view.dart',
      'final class SettingsView {}\n',
    );

    // Assert
    return assertInFile(
      file: 'settings/preferences_provider.dart',
      code: 'final class PreferencesProvider {}\n',
      at: <String>['final class ^PreferencesProvider'],
    );
  }

  Future<void> test_theProviderAndNotItsState() => assertInFile(
    file: 'settings/settings_provider.dart',
    code: '''
final class SettingsState {}

final class SettingsProvider {}
''',
    at: <String>['final class ^SettingsProvider'],
  );

  Future<void> test_anAbstractProviderSharedByFeatures() => assertInFile(
    file: 'common/base_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class BaseState {}

abstract class BaseProvider extends ProviderNotifier<BaseState> {
  BaseProvider() : super(BaseState());
}
''',
  );
}
