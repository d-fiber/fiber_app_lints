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

import 'package:fiber_app_lints/src/rules/strings/unused_string.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnusedStringTest);
  });
}

@reflectiveTest
final class UnusedStringTest extends AppRuleTest {
  static const String _main = 'final class App {}\n';

  @override
  void setUp() {
    rule = UnusedString();
    super.setUp();
  }

  void _csv(String rows) => newFile(
    '$testPackageLibPath/src/common/strings/strings.csv',
    'group;id;en;fr\n$rows',
  );

  Future<void> test_aRowNoFileReads() {
    _csv('tasks;title;Tasks;Tâches\ntasks;remove;Remove;Supprimer\n');
    newFile(
      '$testPackageLibPath/src/features/tasks/tasks_view.dart',
      'final title = S.tasks.title;\n',
    );
    return assertInFile(
      file: 'main.dart',
      code: _main,
      at: <String>['^final class App {}^'],
    );
  }

  Future<void> test_everyRowRead() {
    _csv('tasks;title;Tasks;Tâches\nsettings;sync_now;Sync now;Synchroniser\n');
    newFile(
      '$testPackageLibPath/src/features/tasks/tasks_view.dart',
      'final a = S.tasks.title;\nfinal b = S.settings.syncNow.length;\n',
    );
    return assertInFile(file: 'main.dart', code: _main);
  }

  Future<void> test_aGroupReadWhole() {
    _csv('tasks;title;Tasks;Tâches\ntasks;remove;Remove;Supprimer\n');
    newFile(
      '$testPackageLibPath/src/features/tasks/tasks_view.dart',
      'final texts = S.tasks;\n',
    );
    return assertInFile(file: 'main.dart', code: _main);
  }

  Future<void> test_readInACommentOnly() {
    _csv('tasks;title;Tasks;Tâches\n');
    newFile(
      '$testPackageLibPath/src/features/tasks/tasks_view.dart',
      '// S.tasks.title\nfinal a = 1;\n',
    );
    return assertInFile(
      file: 'main.dart',
      code: _main,
      at: <String>['^final class App {}^'],
    );
  }

  Future<void> test_onlyMainIsChecked() {
    _csv('tasks;remove;Remove;Supprimer\n');
    newFile('$testPackageLibPath/main.dart', _main);
    return assertInFile(file: 'src/common/money_text.dart', code: _main);
  }

  Future<void> test_aCsvWithAMistake() {
    newFile(
      '$testPackageLibPath/src/common/strings/strings.csv',
      'group;id;en\ntasks;title;Tasks\ntasks;title;Again\n',
    );
    return assertInFile(file: 'main.dart', code: _main);
  }

  Future<void> test_noCsv() => assertInFile(file: 'main.dart', code: _main);
}
