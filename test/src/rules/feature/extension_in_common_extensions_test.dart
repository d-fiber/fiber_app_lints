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

import 'package:fiber_app_lints/src/analysis/project/app_only_rule.dart';
import 'package:fiber_app_lints/src/rules/feature/extension_in_common_extensions.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ExtensionInCommonExtensionsTest);
    defineReflectiveTests(ExtensionInCommonExtensionsOutsideAnAppTest);
  });
}

/// An extension the app shares, `CostMoneyExtension`.
const String _shared = '''
extension CostMoneyExtension on int {
  double get amount => this / 100;
}
''';

/// The state `CounterState`, its provider `CounterProvider` and the
/// extension of the state its view reads.
const String _counter = '''
import 'package:fiber_app/fiber_app.dart';

final class CounterState {
  int count = 0;
}

final class CounterProvider extends ProviderNotifier<CounterState> {
  CounterProvider() : super(CounterState());
}

extension CounterStateExtension on CounterState {
  bool get isEmpty => count == 0;
}
''';

@reflectiveTest
final class ExtensionInCommonExtensionsTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ExtensionInCommonExtensions();
    super.setUp();
    newFile('$testPackageLibPath/main.dart', '');
  }

  Future<void> test_anExtensionInAFeature() async {
    // Arrange
    final code = _shared;
    final file = newFile(
      '$testPackageLibPath/src/features/tasks/tasks/cost_money.dart',
      code,
    );

    // Assert
    await assertDiagnosticsInFile(file.path, [
      lint(
        code.indexOf('CostMoneyExtension'),
        'CostMoneyExtension'.length,
        messageContainsAll: <Pattern>[
          "The extension 'CostMoneyExtension' is shared from outside "
              'lib/src/common/extensions/.',
        ],
        correctionContains:
            'Declare the extensions the app shares in '
            'lib/src/common/extensions/: move CostMoneyExtension to '
            'lib/src/common/extensions/.',
      ),
    ]);
  }

  Future<void> test_anExtensionInCommon() => assertInFile(
    file: 'src/common/cost_money.dart',
    code: _shared,
    at: <String>['CostMoneyExtension'],
  );

  Future<void> test_anExtensionInAView() => assertInFile(
    file: 'src/features/tasks/tasks/tasks_view.dart',
    code: _shared,
    at: <String>['CostMoneyExtension'],
  );

  Future<void> test_anExtensionInMain() => assertInFile(
    file: 'main.dart',
    code: _shared,
    at: <String>['CostMoneyExtension'],
  );

  Future<void> test_anExtensionOfAnotherTypeInAProviderFile() => assertInFile(
    file: 'src/features/counter/counter_provider.dart',
    code: '$_counter\n$_shared',
    at: <String>['CostMoneyExtension'],
  );

  Future<void> test_anExtensionInCommonExtensions() => assertInFile(
    file: 'src/common/extensions/cost_money.dart',
    code: _shared,
  );

  Future<void> test_anExtensionInAFolderOfCommonExtensions() => assertInFile(
    file: 'src/common/extensions/money/cost_money.dart',
    code: _shared,
  );

  Future<void> test_theExtensionOfAStateInItsProviderFile() => assertInFile(
    file: 'src/features/counter/counter_provider.dart',
    code: _counter,
  );

  Future<void> test_anExtensionWithoutAName() => assertInFile(
    file: 'src/features/tasks/tasks/widgets/task_tile.dart',
    code: 'extension on int {\n  double get amount => this / 100;\n}\n',
  );

  Future<void> test_anExtensionWithAPrivateName() => assertInFile(
    file: 'src/features/tasks/tasks/widgets/task_tile.dart',
    code: 'extension _Amount on int {\n  double get amount => this / 100;\n}\n',
  );

  Future<void> test_anExtensionType() => assertInFile(
    file: 'src/features/tasks/tasks/task_id.dart',
    code: 'extension type const TaskId(int value) {}\n',
  );

  Future<void> test_aGeneratedFolder() =>
      assertInFile(file: 'gen/logs.dart', code: _shared);

  Future<void> test_aGeneratedPart() => assertInFile(
    file: 'src/features/tasks/tasks/cost_money.g.dart',
    code: _shared,
  );

  Future<void> test_aPackageWithoutMain() async {
    // Arrange
    deleteFile('$testPackageLibPath/main.dart');

    // Assert
    await assertInFile(file: 'src/common/cost_money.dart', code: _shared);
  }

  Future<void> test_aTest() async {
    // Arrange
    final file = newFile('$testPackageRootPath/test/cost_money.dart', _shared);

    // Assert
    await assertDiagnosticsInFile(file.path, []);
  }
}

@reflectiveTest
final class ExtensionInCommonExtensionsOutsideAnAppTest extends AppRuleTest {
  @override
  void setUp() {
    rule = AppOnlyRule(ExtensionInCommonExtensions());
    super.setUp();
    newFile('$testPackageLibPath/main.dart', '');
  }

  Future<void> test_aPackageWithFiberApp() => assertInFile(
    file: 'src/common/cost_money.dart',
    code: _shared,
    at: <String>['CostMoneyExtension'],
  );

  Future<void> test_aPackageWithoutFiberApp() async {
    // Arrange
    dependOnFiberApp(false);

    // Assert
    await assertInFile(file: 'src/common/cost_money.dart', code: _shared);
  }
}
