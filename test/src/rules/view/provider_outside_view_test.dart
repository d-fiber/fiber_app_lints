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

import 'package:fiber_app_lints/src/rules/view/provider_outside_view.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ProviderOutsideViewTest);
  });
}

@reflectiveTest
final class ProviderOutsideViewTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ProviderOutsideView();
    super.setUp();
    newFile('$testPackageLibPath/counter_provider.dart', '''
import 'package:fiber_app/fiber_app.dart';

final class CounterState {
  CounterState({required this.count});

  int count;
}

final class CounterProvider extends ProviderNotifier<CounterState> {
  CounterProvider() : super(CounterState(count: 0));
}
''');
  }

  Future<void> test_inAView() => assertInFile(
    file: 'counter_view.dart',
    code: source('''
import 'counter_provider.dart';

final class CounterView extends StatelessWidget {
  const CounterView();

  CounterProvider create() => CounterProvider();
}
'''),
  );

  Future<void> test_inAWidget() => assertInFile(
    file: 'counter_tile.dart',
    code: source('''
import 'counter_provider.dart';

final class CounterTile extends StatelessWidget {
  const CounterTile();

  CounterProvider create() => CounterProvider();
}
'''),
    at: <String>['^CounterProvider^ create', '=> ^CounterProvider^()'],
  );

  Future<void> test_throughATypedefOfTheProviderFile() {
    newFile('$testPackageLibPath/counter_alias_provider.dart', '''
import 'counter_provider.dart';

typedef Counter = CounterProvider;
''');
    const code = '''
import '../counter_alias_provider.dart';

Object create() => Counter();
''';
    return assertInFile(
      file: 'widgets/counter_tile.dart',
      code: code,
      at: <String>['=> ^Counter^()'],
    );
  }

  Future<void> test_readThroughContext() {
    const code = '''
import '../counter_provider.dart';

T read<T>() => throw 0;

int count() => read<CounterProvider?>()?.state.count ?? 0;
''';
    return assertInFile(
      file: 'widgets/counter_tile.dart',
      code: code,
      at: <String>['read<^CounterProvider?^>'],
    );
  }

  Future<void> test_aGeneratedFile() => assertInFile(
    file: 'gen/app_routes.g.dart',
    code: "import '../counter_provider.dart';\n\nCounterProvider? provider;\n",
  );

  Future<void> test_aStateOutsideAView() => assertInFile(
    file: 'counter_tile.dart',
    code: "import 'counter_provider.dart';\n\nCounterState? state;\n",
  );

  Future<void> test_partsOfAViewAndOfAProvider() {
    newFile(
      '$testPackageLibPath/counter_view.dart',
      "import 'counter_provider.dart';\n\npart 'counter_body.dart';\n",
    );
    newFile('$testPackageLibPath/settings_provider.dart', '''
import 'package:fiber_app/fiber_app.dart';

part 'settings_state.dart';

final class SettingsProvider extends ProviderNotifier<SettingsState> {
  SettingsProvider() : super(SettingsState());
}
''');
    return assertInFile(
      file: 'counter_body.dart',
      code: '''
part of 'counter_view.dart';

CounterProvider create() => CounterProvider();
''',
    ).then(
      (_) => assertInFile(
        file: 'settings_state.dart',
        code: '''
part of 'settings_provider.dart';

final class SettingsState {}

extension SettingsProviderExtension on SettingsProvider {
  bool get isReady => true;
}
''',
      ),
    );
  }
}
