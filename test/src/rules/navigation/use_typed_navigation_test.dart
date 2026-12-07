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

import 'package:fiber_app_lints/src/rules/navigation/use_typed_navigation.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UseTypedNavigationTest);
  });
}

@reflectiveTest
final class UseTypedNavigationTest extends AppRuleTest {
  @override
  void setUp() {
    rule = UseTypedNavigation();
    super.setUp();
  }

  Future<void> test_pushWithAPageRoute() async {
    // Arrange
    const call =
        'Navigator.push(context, MaterialPageRoute(builder: (_) => view))';
    final code = source('''
void open(BuildContext context, Widget view) {
  $call;
}
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: call)]);
  }

  Future<void> test_pop() async {
    // Arrange
    const call = 'Navigator.pop(context, true)';
    final code = source('void close(BuildContext context) => $call;\n');

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: call)]);
  }

  Future<void> test_popOnTheStateOfTheNavigator() async {
    // Arrange
    const call = 'Navigator.of(context).pop()';
    final code = source('void close(BuildContext context) => $call;\n');

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: call)]);
  }

  Future<void> test_lookupAlone() async {
    // Arrange
    final code = source(
      'NavigatorState find(BuildContext context) => Navigator.of(context);\n',
    );

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_otherClassNamedNavigator() async {
    // Arrange
    const code = '''
abstract final class Navigator {
  static void pop() {}
}

void close() => Navigator.pop();
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_tearOffs() async {
    // Arrange
    const onState = 'Navigator.of(context).pop';
    const onClass = 'Navigator.pop';
    final code = source('''
void Function() close(BuildContext context) => $onState;
void Function(BuildContext) closeWith() => $onClass;
NavigatorState find(BuildContext context) => Navigator.of(context);
''');

    // Assert
    await assertDiagnostics(code, [
      lint(
        code.indexOf(onState),
        onState.length,
        messageContainsAll: ['Navigator.pop '],
      ),
      lint(code.indexOf('$onClass;'), onClass.length),
    ]);
  }

  Future<void> test_cascade() async {
    // Arrange
    final code = source('''
void close(BuildContext context) => Navigator.of(context)
  ..pop()
  ..pop();
''');

    // Assert
    await assertDiagnostics(code, [
      lint(code.indexOf('..pop()'), '..pop()'.length),
      lint(code.lastIndexOf('..pop()'), '..pop()'.length),
    ]);
  }

  Future<void> test_generatedFile() async {
    // Arrange
    final file = newFile(
      '$testPackageLibPath/gen/app_routes.g.dart',
      source('void close(BuildContext context) => Navigator.pop(context);\n'),
    );

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }
}
