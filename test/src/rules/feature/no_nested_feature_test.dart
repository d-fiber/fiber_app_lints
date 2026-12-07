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

import 'package:fiber_app_lints/src/rules/feature/no_nested_feature.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoNestedFeatureTest);
  });
}

@reflectiveTest
final class NoNestedFeatureTest extends AppRuleTest {
  static const String _features = 'src/features';

  @override
  void setUp() {
    rule = NoNestedFeature();
    super.setUp();
  }

  void _feature(String folder) {
    final base = folder.split('/').last;
    newFile(
      '$testPackageLibPath/$folder/${base}_view.dart',
      'final class V {}\n',
    );
    newFile(
      '$testPackageLibPath/$folder/${base}_provider.dart',
      'final class P {}\n',
    );
  }

  Future<void> test_theOuterFeature() {
    // Arrange
    _feature('$_features/example/subdir');
    newFile(
      '$testPackageLibPath/$_features/example/example_provider.dart',
      'final class ExampleProvider {}\n',
    );

    // Assert
    return assertInFile(
      file: '$_features/example/example_view.dart',
      code: 'final class ExampleView {}\n',
      at: <String>['final class ^ExampleView'],
    );
  }

  Future<void> test_theInnerFeature() {
    // Arrange
    _feature('$_features/example');
    newFile(
      '$testPackageLibPath/$_features/example/subdir/subdir_provider.dart',
      'final class SubdirProvider {}\n',
    );

    // Assert
    return assertInFile(
      file: '$_features/example/subdir/subdir_view.dart',
      code: 'final class SubdirView {}\n',
      at: <String>['final class ^SubdirView'],
    );
  }

  Future<void> test_theProviderAndNotItsState() {
    // Arrange
    _feature('$_features/example');

    // Assert
    return assertInFile(
      file: '$_features/example/subdir/subdir_provider.dart',
      code: '''
final class SubdirState {}

final class SubdirProvider {}
''',
      at: <String>['final class ^SubdirProvider'],
    );
  }

  Future<void> test_featuresSideBySide() {
    // Arrange
    _feature('$_features/example/subdir2');
    newFile(
      '$testPackageLibPath/$_features/example/subdir/subdir_provider.dart',
      'final class SubdirProvider {}\n',
    );

    // Assert
    return assertInFile(
      file: '$_features/example/subdir/subdir_view.dart',
      code: 'final class SubdirView {}\n',
    );
  }

  Future<void> test_aFeatureWithItsWidgets() {
    // Arrange
    newFile(
      '$testPackageLibPath/$_features/settings/widgets/sync_result_tile.dart',
      'final class SyncResultTile {}\n',
    );

    // Assert
    return assertInFile(
      file: '$_features/settings/settings_view.dart',
      code: 'final class SettingsView {}\n',
    );
  }

  Future<void> test_aViewOutOfTheFeaturesAboveThem() {
    // Arrange
    newFile('$testPackageLibPath/src/home_view.dart', 'final class V {}\n');

    // Assert
    return assertInFile(
      file: '$_features/settings/settings_view.dart',
      code: 'final class SettingsView {}\n',
    );
  }

  Future<void> test_aViewAtTheRootOfLib() {
    // Arrange
    _feature('$_features/settings');

    // Assert
    return assertInFile(
      file: 'home_view.dart',
      code: 'final class HomeView {}\n',
    );
  }
}
