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

import 'dart:io';

import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:fiber_app_lints/src/rules/feature/app_layout.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AppLayoutTest);
  });

  test('a link back to a parent folder of the CSV files is read once', () {
    // Arrange
    final root = Directory.systemTemp.createTempSync('app_layout_test');
    addTearDown(() => root.deleteSync(recursive: true));
    final assets = Directory(p.join(root.path, 'assets'))..createSync();
    File(p.join(assets.path, 'strings.csv')).writeAsStringSync('group;id;en\n');
    Link(p.join(assets.path, 'loop')).createSync(root.path);
    final package = PhysicalResourceProvider.INSTANCE.getFolder(root.path);

    // Act
    final misplaced = AppLayout.misplacedCsvOf(package);

    // Assert
    expect(misplaced, <String>['assets/strings.csv']);
  });
}

@reflectiveTest
final class AppLayoutTest extends AppRuleTest {
  static const String _code = 'final class Tasks {}\n';

  @override
  void setUp() {
    rule = AppLayout();
    super.setUp();
    newFile('$testPackageLibPath/main.dart', 'void main() {}\n');
    _strings('lib/src/common/strings/strings.csv');
  }

  void _strings(String path) => newFile('$testPackageRootPath/$path', 'group;id;en\n');

  Future<void> test_aFeatureInFeatures() => assertInFile(file: 'src/features/tasks/tasks_view.dart', code: _code);

  Future<void> test_aSharedFileInCommon() => assertInFile(file: 'src/common/money_text.dart', code: _code);

  Future<void> test_aSharedWidgetInCommonWidgets() =>
      assertInFile(file: 'src/common/widgets/choice_control.dart', code: _code);

  Future<void> test_aGeneratedFile() => assertInFile(file: 'gen/app/routes.g.dart', code: _code);

  Future<void> test_theGeneratedTheme() => assertInFile(file: 'gen/theme/colors.g.dart', code: _code);

  Future<void> test_aFeatureOutOfFeatures() =>
      assertInFile(file: 'tasks/tasks_view.dart', code: _code, at: <String>['^final^ class']);

  Future<void> test_aFeatureOutOfAFolderOfFeatures() async {
    // Arrange
    final file = newFile('$testPackageLibPath/src/features/tasks_provider.dart', _code);

    // Assert
    await assertDiagnosticsInFile(file.path, [lint(0, 5, correctionContains: 'lib/src/features/<feature>/')]);
  }

  Future<void> test_aProviderInCommon() =>
      assertInFile(file: 'src/common/tasks_provider.dart', code: _code, at: <String>['^final^ class']);

  Future<void> test_aFileAtTheRootOfLib() async {
    // Arrange
    final file = newFile('$testPackageLibPath/app.dart', _code);

    // Assert
    await assertDiagnosticsInFile(file.path, [
      lint(0, 5, messageContainsAll: <String>['lib/app.dart is out']),
    ]);
  }

  Future<void> test_anEmptyFileOutOfPlace() => assertInFile(file: 'app.dart', code: '', at: <String>['^^']);

  Future<void> test_aFileOfCommentsOutOfPlace() =>
      assertInFile(file: 'app.dart', code: '// The app.\n', at: <String>['^^// The app.']);

  Future<void> test_mainWithItsStrings() => assertInFile(file: 'main.dart', code: _code);

  Future<void> test_mainWithoutStrings() {
    // Arrange
    deleteFile('$testPackageRootPath/lib/src/common/strings/strings.csv');

    // Assert
    return assertInFile(file: 'main.dart', code: _code, at: <String>['^final^ class']);
  }

  Future<void> test_stringsAtTheFormerPlace() async {
    // Arrange
    deleteFile('$testPackageRootPath/lib/src/common/strings/strings.csv');
    _strings('lib/src/common/strings.csv');
    final file = newFile('$testPackageLibPath/main.dart', _code);

    // Assert
    await assertDiagnosticsInFile(file.path, [
      lint(
        0,
        5,
        messageContainsAll: <String>['lib/src/common/strings.csv is out'],
        correctionContains:
            'Move it to lib/src/common/strings/strings.csv, from the app '
            'folder: mkdir -p lib/src/common/strings && git mv '
            'lib/src/common/strings.csv lib/src/common/strings/strings.csv.',
      ),
    ]);
  }

  Future<void> test_stringsAtBothPlaces() async {
    // Arrange
    _strings('lib/src/common/strings.csv');
    final file = newFile('$testPackageLibPath/main.dart', _code);

    // Assert
    await assertDiagnosticsInFile(file.path, [
      lint(
        0,
        5,
        messageContainsAll: <String>['lib/src/common/strings.csv is out'],
        correctionContains: 'git mv lib/src/common/strings.csv',
      ),
    ]);
  }

  Future<void> test_stringsMovedToAssets() {
    // Arrange
    _strings('assets/strings.csv');

    // Assert
    return assertInFile(file: 'main.dart', code: _code, at: <String>['^final^ class']);
  }

  Future<void> test_stringsWithAnUppercaseExtension() {
    // Arrange
    _strings('assets/Strings.CSV');

    // Assert
    return assertInFile(file: 'main.dart', code: _code, at: <String>['^final^ class']);
  }

  Future<void> test_aPackageInsideTheApp() async {
    // Arrange
    const package = 'packages/widgets';
    newFile('$testPackageRootPath/$package/pubspec.yaml', 'name: widgets\n');
    final file = newFile('$testPackageRootPath/$package/lib/widgets.dart', _code);

    // Assert
    await assertDiagnosticsInFile(file.path, []);
  }

  Future<void> test_anAppInsideAnotherPackage() async {
    // Arrange
    const app = 'packages/demo';
    newFile('$testPackageRootPath/$app/pubspec.yaml', 'name: demo\n');
    newFile('$testPackageRootPath/$app/lib/main.dart', 'void main() {}\n');
    final file = newFile('$testPackageRootPath/$app/lib/app.dart', _code);

    // Assert
    await assertDiagnosticsInFile(file.path, [
      lint(0, 5, messageContainsAll: <String>['lib/app.dart is out']),
    ]);
  }

  Future<void> test_aPackageThatIsNotAnApp() {
    // Arrange
    deleteFile('$testPackageLibPath/main.dart');

    // Assert
    return assertInFile(file: 'tasks.dart', code: _code);
  }

  Future<void> test_aCsvFileOfDataInAssets() {
    newFile('$testPackageRootPath/assets/data/products.csv', 'name,price\nA,1\n');
    return assertInFile(file: 'main.dart', code: _code);
  }

  Future<void> test_aTableOfTextsAfterAByteOrderMarkInAssets() {
    newFile('$testPackageRootPath/assets/l10n/texts.csv', '﻿group;id;en\r\n');
    return assertInFile(file: 'main.dart', code: _code, at: <String>['^final^ class']);
  }
}
