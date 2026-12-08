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

import 'package:fiber_app_lints/src/fixes/strings/move_to_common.dart';
import 'package:fiber_app_lints/src/fixes/strings/remove_unused_string.dart';
import 'package:fiber_app_lints/src/rules/strings/repeated_string.dart';
import 'package:fiber_app_lints/src/rules/strings/unused_string.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(MoveToCommonTest);
    defineReflectiveTests(RemoveUnusedStringTest);
  });
}

const String _stub =
    'abstract final class S {\n'
    '  static dynamic tasks;\n'
    '  static dynamic settings;\n'
    '  static dynamic common;\n'
    '}\n';

@reflectiveTest
final class MoveToCommonTest extends AppRuleTest {
  String get _csvPath => '$testPackageLibPath/src/common/strings/strings.csv';

  @override
  void setUp() {
    rule = RepeatedString();
    super.setUp();
    newFile('$testPackageLibPath/main.dart', 'final class App {}\n');
    newFile('$testPackageLibPath/gen/strings.g.dart', _stub);
  }

  Future<void> test_movesTheRowsAndRenamesEveryUse() async {
    // Arrange
    newFile(
      _csvPath,
      'group;id;en;fr\n'
      'tasks;settings;Settings;Réglages\n'
      'tasks;add;Add;Ajouter\n'
      'settings;title;Settings;Réglages\n',
    );
    final other = newFile(
      '$testPackageLibPath/src/features/settings/settings_view.dart',
      "import '../../../gen/strings.g.dart';\nfinal b = S.settings.title;\n",
    );
    const code =
        "import '../../../gen/strings.g.dart';\n"
        'final a = S.tasks.settings;\n';
    await assertInFile(
      file: 'src/features/tasks/tasks_view.dart',
      code: code,
      at: <String>['S.tasks.settings'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MoveToCommon.new, provider: resourceProvider);

    // Assert
    expect(
      files[_csvPath],
      'group;id;en;fr\n'
      'common;settings;Settings;Réglages\n'
      'tasks;add;Add;Ajouter\n',
    );
    expect(
      files[result.path],
      "import '../../../gen/strings.g.dart';\nfinal a = S.common.settings;\n",
    );
    expect(
      files[other.path],
      "import '../../../gen/strings.g.dart';\nfinal b = S.common.settings;\n",
    );
    expect(
      files['$testPackageLibPath/gen/strings.g.dart'],
      allOf(contains('_Common'), isNot(contains('_Settings'))),
    );
  }

  Future<void> test_nothingWhenAGroupIsReadWhole() async {
    // Arrange
    newFile(
      _csvPath,
      'group;id;en;fr\n'
      'tasks;settings;Settings;Réglages\n'
      'settings;title;Settings;Réglages\n',
    );
    newFile(
      '$testPackageRootPath/test/settings_test.dart',
      "import 'package:test/gen/strings.g.dart';\nfinal all = S.settings;\n",
    );
    await assertInFile(
      file: 'src/features/tasks/tasks_view.dart',
      code:
          "import '../../../gen/strings.g.dart';\n"
          'final a = S.tasks.settings;\n',
      at: <String>['S.tasks.settings'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MoveToCommon.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }
}

@reflectiveTest
final class RemoveUnusedStringTest extends AppRuleTest {
  String get _csvPath => '$testPackageLibPath/src/common/strings/strings.csv';

  @override
  void setUp() {
    rule = UnusedString();
    super.setUp();
  }

  Future<void> test_removesTheRowAndWritesTheGetters() async {
    // Arrange
    newFile(
      _csvPath,
      'group;id;en;fr\r\n'
      'tasks;title;Tasks;Tâches\r\n'
      'tasks;remove;Remove;Supprimer\r\n',
    );
    newFile(
      '$testPackageLibPath/src/features/tasks/tasks_view.dart',
      'final title = S.tasks.title;\n',
    );
    await assertInFile(
      file: 'main.dart',
      code: 'final class App {}\n',
      at: <String>['^final class App {}^'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: RemoveUnusedString.new, provider: resourceProvider);

    // Assert
    expect(files[_csvPath], 'group;id;en;fr\r\ntasks;title;Tasks;Tâches\r\n');
    expect(
      files['$testPackageLibPath/gen/strings.g.dart'],
      allOf(contains('title'), isNot(contains('remove'))),
    );
  }
}
