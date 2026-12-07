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

// `ExpectedDiagnostic` is not exported by the public library.
// ignore: implementation_imports
import 'package:analyzer_testing/src/analysis_rule/pub_package_resolution.dart'
    show ExpectedDiagnostic;
import 'package:fiber_app_lints/src/rules/view/unused_provider.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnusedProviderTest);
  });
}

/// A provider of a counter, alone in its file.
const String _provider = '''
import 'package:fiber_app/fiber_app.dart';

final class CounterState {
  CounterState({required this.count});

  int count;
}

final class CounterProvider extends ProviderNotifier<CounterState> {
  CounterProvider() : super(CounterState(count: 0));
}
''';

@reflectiveTest
final class UnusedProviderTest extends AppRuleTest {
  @override
  void setUp() {
    rule = UnusedProvider();
    super.setUp();
  }

  Future<void> test_usedByAView() {
    newFile(
      '$testPackageLibPath/counter/counter_view.dart',
      source('''
import 'counter_provider.dart';

final class CounterView extends StatelessWidget {
  const CounterView();

  CounterProvider create() => CounterProvider();
}
'''),
    );
    return assertInFile(file: 'counter/counter_provider.dart', code: _provider);
  }

  Future<void> test_usedByNoView() => assertInFile(
    file: 'counter/counter_provider.dart',
    code: _provider,
    at: <String>['final class ^CounterProvider'],
  );

  Future<void> test_namedOutsideAView() {
    newFile(
      '$testPackageLibPath/counter/counter_tile.dart',
      "import 'counter_provider.dart';\n\nCounterProvider create() => "
          'CounterProvider();\n',
    );
    return assertInFile(
      file: 'counter/counter_provider.dart',
      code: _provider,
      at: <String>['final class ^CounterProvider'],
    );
  }

  Future<void> test_namedInACommentAndAStringOfAView() {
    newFile(
      '$testPackageLibPath/counter/counter_view.dart',
      "// The shell creates CounterProvider.\nconst String name = 'CounterProvider';\n",
    );
    return assertInFile(
      file: 'counter/counter_provider.dart',
      code: _provider,
      at: <String>['final class ^CounterProvider'],
    );
  }

  Future<void> test_readInAnInterpolationOfAView() {
    newFile(
      '$testPackageLibPath/counter/counter_view.dart',
      "import 'counter_provider.dart';\n\n"
          "String name() => '\${CounterProvider()}';\n",
    );
    return assertInFile(file: 'counter/counter_provider.dart', code: _provider);
  }

  Future<void> test_aNameWithADollar() {
    newFile(
      '$testPackageLibPath/counter/counter_view.dart',
      "import 'counter_provider.dart';\n\n"
          r'Counter$Provider create() => Counter$Provider();'
          '\n',
    );
    return assertInFile(
      file: 'counter/counter_provider.dart',
      code: _provider.replaceAll('CounterProvider', r'Counter$Provider'),
    );
  }

  Future<void> test_theViewOfTheFileInTheCorrection() {
    final code = _provider.replaceAll(
      'CounterProvider',
      'HTTPSettingsProvider',
    );
    final written = newFile(
      '$testPackageLibPath/http_settings/http_settings_provider.dart',
      code,
    );
    return assertDiagnosticsInFile(written.path, <ExpectedDiagnostic>[
      lint(
        code.indexOf('HTTPSettingsProvider extends'),
        'HTTPSettingsProvider'.length,
        correctionContains: 'its view, http_settings_view.dart:',
      ),
    ]);
  }

  Future<void> test_anotherProviderOfTheSameStart() {
    newFile(
      '$testPackageLibPath/counter/counter_view.dart',
      'final class CounterProviderView {}\n',
    );
    return assertInFile(
      file: 'counter/counter_provider.dart',
      code: _provider,
      at: <String>['final class ^CounterProvider'],
    );
  }
}
