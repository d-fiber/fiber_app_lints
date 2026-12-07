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

import 'package:analyzer_testing/src/analysis_rule/pub_package_resolution.dart'
    show ExpectedDiagnostic;
import 'package:fiber_app_lints/src/rules/view/controller_in_view.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ControllerInViewTest);
  });
}

@reflectiveTest
final class ControllerInViewTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ControllerInView();
    super.setUp();
  }

  Future<void> test_controllerInAView() {
    final code = source('''
Object build() => TextEditingController();
''');
    return assertInFile(
      file: 'add_task/add_task_view.dart',
      code: code,
      at: <String>['=> ^TextEditingController^('],
    );
  }

  Future<void> test_theMessageNamesTheController() async {
    final code = source('''
Object build() => TextEditingController();
''');
    newFile('$testPackageLibPath/add_task/add_task_view.dart', code);
    await assertDiagnosticsInFile(
      '$testPackageLibPath/add_task/add_task_view.dart',
      <ExpectedDiagnostic>[
        lint(
          code.indexOf('TextEditingController('),
          'TextEditingController'.length,
          messageContainsAll: <Pattern>['creates a TextEditingController.'],
          correctionContains: 'state of the provider, dispose',
        ),
      ],
    );
  }

  Future<void> test_aControllerThatTicksNamesTheMixin() async {
    final code = source('''
Object build(TickerProvider vsync) => AnimationController(vsync: vsync);
''');
    newFile('$testPackageLibPath/add_task/add_task_view.dart', code);
    await assertDiagnosticsInFile(
      '$testPackageLibPath/add_task/add_task_view.dart',
      <ExpectedDiagnostic>[
        lint(
          code.indexOf('AnimationController('),
          'AnimationController'.length,
          messageContainsAll: <Pattern>['creates an AnimationController.'],
          correctionContains: 'with ProviderTickerMixin<State>',
        ),
      ],
    );
  }

  Future<void> test_focusNodeInAWidget() {
    final code = source('''
Object build() => FocusNode();
''');
    return assertInFile(
      file: 'add_task/widgets/title_field.dart',
      code: code,
      at: <String>['=> ^FocusNode^('],
    );
  }

  Future<void> test_throughATypedef() {
    final code = source('''
typedef Field = TextEditingController;

Object build() => Field();
''');
    return assertInFile(
      file: 'add_task/add_task_view.dart',
      code: code,
      at: <String>['=> ^Field^('],
    );
  }

  Future<void> test_throughADotShorthand() {
    final code = source('''
TextEditingController build() => .new();
''');
    return assertInFile(
      file: 'add_task/add_task_view.dart',
      code: code,
      at: <String>['=> ^.new^('],
    );
  }

  Future<void> test_throughATearOff() {
    final code = source('''
Object build() => ScrollController.new;
''');
    return assertInFile(
      file: 'add_task/add_task_view.dart',
      code: code,
      at: <String>['=> ^ScrollController^.new'],
    );
  }

  Future<void> test_aSubclass() {
    final code = source('''
final class TitleController extends TextEditingController {}

Object build() => TitleController();
''');
    return assertInFile(
      file: 'add_task/widgets/title_field.dart',
      code: code,
      at: <String>['=> ^TitleController^('],
    );
  }

  Future<void> test_aWidgetOfANestedFolder() {
    final code = source('''
Object build() => FocusNode();
''');
    return assertInFile(
      file: 'add_task/widgets/fields/title_field.dart',
      code: code,
      at: <String>['=> ^FocusNode^('],
    );
  }

  Future<void> test_aTypeWithoutCreation() => assertInFile(
    file: 'add_task/widgets/title_field.dart',
    code: source('''
final class TitleField {
  final TextEditingController controller;

  const TitleField({required this.controller});
}
'''),
  );

  Future<void> test_inTheProvider() => assertInFile(
    file: 'add_task/add_task_provider.dart',
    code: source('''
Object build() => ScrollController();
'''),
  );

  Future<void> test_aPartOfAView() {
    newFile(
      '$testPackageLibPath/add_task/add_task_view.dart',
      "import 'package:flutter/material.dart';\n\npart 'add_task_body.dart';\n",
    );
    const code = '''
part of 'add_task_view.dart';

Object build() => TextEditingController();
''';
    return assertInFile(
      file: 'add_task/add_task_body.dart',
      code: code,
      at: <String>['=> ^TextEditingController^('],
    );
  }
}
