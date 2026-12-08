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

import 'package:fiber_app_lints/src/rules/provider/provider_state_extension.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ProviderStateExtensionTest);
  });
}

/// The state `CounterState` and its provider `CounterProvider`.
const String _counter = '''
final class CounterState {
  int count = 0;
  int step = 1;
}

final class CounterProvider extends ProviderNotifier<CounterState> {
  CounterProvider() : super(CounterState());
}
''';

/// The import of `ProviderNotifier`.
const String _import = "import 'package:fiber_app/fiber_app.dart';\n\n";

@reflectiveTest
final class ProviderStateExtensionTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ProviderStateExtension();
    super.setUp();
  }

  Future<void> test_extensionsAtTheBottom() => assertInFile(
    file: 'counter_provider.dart',
    code:
        '''
$_import$_counter
extension on CounterState {
  int get next => count + step;
}

extension CounterStateExtension on CounterState {
  bool get isEmpty => count == 0;
}
''',
  );

  Future<void> test_otherName() => assertInFile(
    file: 'counter_provider.dart',
    code:
        '''
$_import$_counter
extension CounterHelpers on CounterState {
  bool get isEmpty => count == 0;
}
''',
    at: <String>['CounterHelpers'],
  );

  Future<void> test_aboveTheProvider() => assertInFile(
    file: 'counter_provider.dart',
    code:
        '''
${_import}final class CounterState {
  int count = 0;
}

extension on CounterState {
  bool get isEmpty => count == 0;
}

final class CounterProvider extends ProviderNotifier<CounterState> {
  CounterProvider() : super(CounterState());
}
''',
    at: <String>['extension'],
  );

  Future<void> test_secondExtensionWithoutAName() {
    const code =
        '''
$_import$_counter
extension on CounterState {
  int get next => count + step;
}

extension on CounterState {
  int get previous => count - step;
}
''';
    final file = newFile('$testPackageLibPath/counter_provider.dart', code);
    return assertDiagnosticsInFile(file.path, [
      lint(code.lastIndexOf('extension on'), 'extension'.length),
    ]);
  }

  Future<void> test_extensionInAnotherFile() {
    newFile('$testPackageLibPath/counter_provider.dart', '$_import$_counter');
    return assertInFile(
      file: 'counter_view.dart',
      code: '''
import 'counter_provider.dart';

extension CounterStateExtension on CounterState {
  bool get isEmpty => count == 0;
}
''',
      at: <String>['CounterStateExtension'],
    );
  }

  Future<void> test_extensionOfAStateOfAnotherPackage() => assertInFile(
    file: 'price_view.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

extension on Money {
  bool get isFree => minorUnits == 0;
}
''',
  );

  Future<void> test_extensionOfAClassThatIsNoState() {
    newFile('$testPackageLibPath/counter_provider.dart', '''
${_import}final class CounterLabel {
  String text = '';
}

$_counter''');
    return assertInFile(
      file: 'counter_view.dart',
      code: '''
import 'counter_provider.dart';

extension on CounterLabel {
  bool get isEmpty => text.isEmpty;
}
''',
    );
  }
}
