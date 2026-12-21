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

import 'package:fiber_app_lints/src/rules/strings/repeated_string.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(RepeatedStringTest);
  });
}

@reflectiveTest
final class RepeatedStringTest extends AppRuleTest {
  @override
  void setUp() {
    rule = RepeatedString();
    newFile('$testPackageLibPath/main.dart', 'final class App {}\n');
    newFile(
      '$testPackageLibPath/gen/app/strings.g.dart',
      'abstract final class S {\n'
          '  static dynamic tasks;\n'
          '  static dynamic settings;\n'
          '  static dynamic common;\n'
          '}\n',
    );
    super.setUp();
  }

  void _csv(String rows) => newFile('$testPackageLibPath/src/common/strings/strings.csv', 'group;id;en;fr\n$rows');

  Future<void> test_theSameTextsOnTwoRows() {
    _csv(
      'tasks;settings;Settings;Réglages\n'
      'settings;title;Settings;Réglages\n',
    );
    return assertInFile(
      file: 'src/features/tasks/tasks_view.dart',
      code:
          "import '../../../gen/app/strings.g.dart';\n"
          'final a = S.tasks.settings;\nfinal b = S.settings.title;\n',
      at: <String>['S.tasks.settings', 'S.settings.title'],
    );
  }

  Future<void> test_throughAPrefixAndAChain() {
    _csv(
      'tasks;settings;Settings;Réglages\n'
      'settings;title;Settings;Réglages\n',
    );
    return assertInFile(
      file: 'src/features/tasks/tasks_view.dart',
      code:
          "import '../../../gen/app/strings.g.dart' as texts;\n"
          'final a = texts.S.tasks.settings.length;\n',
      at: <String>['texts.S.tasks.settings.length'],
    );
  }

  Future<void> test_theRowOfCommonItself() {
    _csv(
      'common;cancel;Cancel;Annuler\n'
      'tasks;cancel;Cancel;Annuler\n',
    );
    return assertInFile(
      file: 'src/features/tasks/tasks_view.dart',
      code:
          "import '../../../gen/app/strings.g.dart';\n"
          'final a = S.common.cancel;\nfinal b = S.tasks.cancel;\n',
      at: <String>['S.tasks.cancel'],
    );
  }

  Future<void> test_twoTranslationsOfOneWord() {
    _csv(
      'tasks;open;Open;Ouvrir\n'
      'store;open;Open;Ouvert\n',
    );
    return assertInFile(
      file: 'src/features/tasks/tasks_view.dart',
      code:
          "import '../../../gen/app/strings.g.dart';\n"
          'final a = S.tasks.open;\n',
    );
  }

  Future<void> test_aGeneratedFile() {
    _csv(
      'tasks;settings;Settings;Réglages\n'
      'settings;title;Settings;Réglages\n',
    );
    return assertInFile(file: 'gen/app/routes.g.dart', code: "import 'strings.g.dart';\nfinal a = S.tasks.settings;\n");
  }

  Future<void> test_inAComment() {
    _csv(
      'tasks;settings;Settings;Réglages\n'
      'settings;title;Settings;Réglages\n',
    );
    return assertInFile(file: 'src/features/tasks/tasks_view.dart', code: '// S.tasks.settings\nfinal a = 1;\n');
  }

  Future<void> test_theCorrectionReadsAnExistingStringFirst() {
    // Arrange
    _csv(
      'tasks;settings;Settings;Réglages\n'
      'settings;title;Settings;Réglages\n'
      'common;cancel;Cancel;Annuler\n'
      'tasks;cancel;Cancel;Annuler\n',
    );
    const code =
        "import '../../../gen/app/strings.g.dart';\n"
        'final a = S.tasks.settings;\nfinal b = S.tasks.cancel;\n';
    final written = newFile('$testPackageLibPath/src/features/tasks/tasks_view.dart', code);

    // Assert
    return assertDiagnosticsInFile(written.path, [
      lint(
        code.indexOf('S.tasks.settings'),
        'S.tasks.settings'.length,
        correctionContains: RegExp(r'^Read S\.settings\.title in place of this row and remove it, or, when .*common'),
      ),
      lint(
        code.indexOf('S.tasks.cancel'),
        'S.tasks.cancel'.length,
        correctionContains: 'Read S.common.cancel, which already says it, and remove this row.',
      ),
    ]);
  }
}
