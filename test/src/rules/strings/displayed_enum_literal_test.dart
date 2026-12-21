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
import 'package:fiber_app_lints/src/rules/strings/displayed_enum_literal.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(DisplayedEnumLiteralTest);
  });
}

@reflectiveTest
final class DisplayedEnumLiteralTest extends AppRuleTest {
  @override
  void setUp() {
    rule = DisplayedEnumLiteral();
    newFile('/package/services/lib/models/download_state.dart', 'enum DownloadState { running, paused }\n');
    newPackage('fiber_forge_sdk').addFile(
      'lib/curve.dart',
      "enum FlutterCurve {\n  easeIn('easeIn');\n\n  final String code;\n\n  const FlutterCurve(this.code);\n}\n",
    );
    super.setUp();
  }

  Future<void> test_enumOfTheServices() {
    // Arrange
    final code = source('''
import 'package:services/models/download_state.dart';

Widget label(DownloadState state) => Text(state.name);
''');

    // Assert
    return assertInFile(
      file: 'src/features/downloads/widgets/row.dart',
      code: code,
      at: <String>['Text(^state.name^)'],
    );
  }

  Future<void> test_enumOfAnotherPackageOrAComputedText() {
    // Arrange
    final code = source('''
import 'package:fiber_forge_sdk/curve.dart';

enum Source {
  google,
  asset;

  String get label => switch (this) {
    Source.google => 'Google Fonts',
    Source.asset => 'Assets',
  };
}

Widget curve(FlutterCurve curve) => Text(curve.name);

Widget code(FlutterCurve curve) => Text(curve.code);

Widget source(Source source) => Text(source.label);
''');

    // Assert
    return assertInFile(file: 'src/features/theme/widgets/curve.dart', code: code);
  }

  Future<void> test_nameInAText() {
    // Arrange
    final code = source('''
enum TaskStatus { todo, inProgress }

Widget label(TaskStatus status) => Text(status.name);
''');

    // Assert
    return assertInFile(file: 'src/features/tasks/widgets/label.dart', code: code, at: <String>['Text(^status.name^)']);
  }

  Future<void> test_interpolationAndToString() {
    // Arrange
    final code = source(r'''
enum TaskStatus { todo, inProgress }

Widget label(TaskStatus status) => Tooltip(message: 'Status: $status', child: Text(status.toString()));
''');

    // Assert
    return assertInFile(
      file: 'src/features/tasks/widgets/label.dart',
      code: code,
      at: <String>[r"'Status: ^$status^'", 'Text(^status.toString()^)'],
    );
  }

  Future<void> test_literalFieldInTheExtensionOfTheState() {
    // Arrange
    const code = '''
import 'package:fiber_app/fiber_app.dart';

enum WeatherCity {
  paris('Paris'),
  reykjavik('Reykjavík');

  final String name;

  const WeatherCity(this.name);
}

final class ForecastState {
  WeatherCity city = WeatherCity.paris;
}

final class ForecastProvider extends ProviderNotifier<ForecastState> {
  ForecastProvider() : super(ForecastState());
}

extension ForecastStateExtension on ForecastState {
  List<String> get cityNames => WeatherCity.values.map((city) => city.name).toList();

  String get title => city.name;

  String get cityKey => city.name;
}
''';

    // Assert
    return assertInFile(
      file: 'src/features/weather/forecast/forecast_provider.dart',
      code: code,
      at: <String>['(city) => ^city.name^', 'title => ^city.name^'],
    );
  }

  Future<void> test_throughASwitchOrAList() {
    // Arrange
    final code = source('''
enum TaskStatus { todo, inProgress }

Widget label(TaskStatus status, bool isShort) => Text(switch (isShort) {
  true => 'short',
  false => status.name,
});

Widget tooltip(TaskStatus status) => Tooltip(message: [status.name].first);
''');

    // Assert
    return assertInFile(
      file: 'src/features/tasks/widgets/label.dart',
      code: code,
      at: <String>['false => ^status.name^'],
    );
  }

  Future<void> test_usesThatAreNotShown() {
    // Arrange
    final code = source(r'''
enum TaskStatus { todo, inProgress }

final class Analytics {
  static void track(String event) {}
}

bool isTodo(TaskStatus status) => status.name == 'todo';

Key keyOf(TaskStatus status) => Key(status.name);

void log(TaskStatus status) => Analytics.track('status_$status');

Widget label(TaskStatus status, String text) => Text(text, semanticsLabel: null);
''');

    // Assert
    return assertInFile(file: 'src/features/tasks/widgets/label.dart', code: code);
  }

  Future<void> test_privateExtensionOfTheState() {
    // Arrange
    const code = '''
import 'package:fiber_app/fiber_app.dart';

enum Mode { light, dark }

final class SettingsState {
  Mode mode = Mode.light;
}

final class SettingsProvider extends ProviderNotifier<SettingsState> {
  SettingsProvider() : super(SettingsState());

  String get storedMode => state.mode.name;
}

extension on SettingsState {
  String get modeId => mode.name;
}
''';

    // Assert
    return assertInFile(file: 'src/features/settings/settings_provider.dart', code: code);
  }
}
