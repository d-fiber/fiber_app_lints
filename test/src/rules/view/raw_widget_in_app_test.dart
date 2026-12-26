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

import 'package:fiber_app_lints/src/rules/view/raw_widget_in_app.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() => defineReflectiveSuite(() => defineReflectiveTests(RawWidgetInAppTest));

/// The raw widgets of `fiber_app` the tests build.
const String _rawWidgets = '''
import 'package:flutter/widgets.dart';

final class RawButton extends StatelessWidget {
  const RawButton({required void Function() onPressed});
}

final class RawSpinner extends StatelessWidget {
  const RawSpinner();
}

final class Raw extends StatelessWidget {
  const Raw();
}
''';

/// The generated `Button` of the app, built on `RawButton`, with its
/// private style.
const String _button = '''
import 'package:fiber_app/raw.dart';
import 'package:flutter/widgets.dart';

final class Button extends StatelessWidget {
  const Button.primary({required this.onPressed});

  final void Function() onPressed;

  Widget build() => RawButton(onPressed: onPressed);
}

final class _ButtonStyle {
  const _ButtonStyle();
}
''';

/// A view whose `build` returns [built].
String _viewBuilding({required String built, String imports = ''}) =>
    "import 'package:fiber_app/raw.dart';\n"
    "import 'package:flutter/widgets.dart';\n"
    '$imports\n'
    'final class HomeView extends StatelessWidget {\n'
    '  const HomeView();\n'
    '\n'
    '  Widget build() => $built;\n'
    '}\n';

@reflectiveTest
final class RawWidgetInAppTest extends AppRuleTest {
  @override
  void setUp() {
    rule = RawWidgetInApp();
    super.setUp();
    newPackage('fiber_app').addFile('lib/raw.dart', _rawWidgets);
    newFile('$testPackageLibPath/gen/widgets/button/button.g.dart', _button);
  }

  Future<void> test_aRawWidgetTheAppGenerates() async {
    // Act
    await assertInFile(
      file: 'src/features/home/home_view.dart',
      code: _viewBuilding(built: 'RawButton(onPressed: () {})'),
      at: <String>['=> ^RawButton^('],
    );

    // Assert
    expect(result.diagnostics.single.message, contains("'Button'"));
  }

  Future<void> test_aRawWidgetTheAppDoesNotGenerate() => assertInFile(
    file: 'src/features/home/home_view.dart',
    code: _viewBuilding(built: 'const RawSpinner()'),
  );

  Future<void> test_aClassNamedRawOnly() => assertInFile(
    file: 'src/features/home/home_view.dart',
    code: _viewBuilding(built: 'const Raw()'),
  );

  Future<void> test_theGeneratedWidget() => assertInFile(
    file: 'src/features/home/home_view.dart',
    code: _viewBuilding(
      built: 'Button.primary(onPressed: () {})',
      imports: "import '../../../gen/widgets/button/button.g.dart';\n",
    ).replaceFirst("import 'package:fiber_app/raw.dart';\n", ''),
  );

  Future<void> test_theFileOfTheGeneratedWidget() =>
      assertInFile(file: 'gen/widgets/button/button.g.dart', code: _button);

  Future<void> test_aRawWidgetOfTheAppItself() => assertInFile(
    file: 'src/common/widgets/raw_button.dart',
    code:
        "import 'package:flutter/widgets.dart';\n\n"
        'final class RawButton extends StatelessWidget {\n'
        '  const RawButton();\n'
        '}\n\n'
        'final Widget button = RawButton();\n',
  );
}
