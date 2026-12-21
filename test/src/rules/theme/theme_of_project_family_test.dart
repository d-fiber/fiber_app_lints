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

import 'package:analyzer_testing/utilities/utilities.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_of_project_family.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeOfProjectFamilyTest);
  });

  group('ThemeOfProjectFamily.familyOfLibrary', () {
    test('names the family of each theme library', () {
      // Act
      final families = <String?>[
        for (final family in ThemeOfProjectFamily.families)
          ThemeOfProjectFamily.familyOfLibrary('package:fiber_app/theme/$family.dart'),
      ];

      // Assert
      expect(families, ThemeOfProjectFamily.families);
    });

    test('names no family for another library', () {
      // Act
      final families = <String?>[
        ThemeOfProjectFamily.familyOfLibrary('package:fiber_app/fiber_app.dart'),
        ThemeOfProjectFamily.familyOfLibrary('package:fiber_app/theme/tv.dart'),
        ThemeOfProjectFamily.familyOfLibrary('theme/mobile.dart'),
      ];

      // Assert
      expect(families, everyElement(isNull));
    });
  });
}

@reflectiveTest
final class ThemeOfProjectFamilyTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ThemeOfProjectFamily();
    super.setUp();
    newPackage('fiber_app')
      ..addFile('lib/fiber_app.dart', 'final class AppRoot {}\n')
      ..addFile('lib/theme/mobile.dart', 'final class BaseTheme {}\n')
      ..addFile('lib/theme/desktop.dart', 'final class BaseTheme {}\n')
      ..addFile('lib/theme/web.dart', 'final class BaseTheme {}\n');
    _madeFor('mobile');
  }

  Future<void> test_theThemeOfTheFamily() => assertInFile(
    file: 'src/features/home/home_view.dart',
    code: "import 'package:fiber_app/theme/mobile.dart';\n\nBaseTheme? theme;\n",
  );

  Future<void> test_theThemeOfAnotherFamily() => assertInFile(
    file: 'src/features/home/home_view.dart',
    code: "import 'package:fiber_app/theme/desktop.dart';\n\nBaseTheme? theme;\n",
    at: <String>["'package:fiber_app/theme/desktop.dart'"],
  );

  Future<void> test_anExportOfAnotherFamily() => assertInFile(
    file: 'src/features/home/home_view.dart',
    code: "export 'package:fiber_app/theme/web.dart';\n",
    at: <String>["'package:fiber_app/theme/web.dart'"],
  );

  Future<void> test_aWebApp() {
    _madeFor('web');
    return assertInFile(
      file: 'src/features/home/home_view.dart',
      code: "import 'package:fiber_app/theme/mobile.dart';\n\nBaseTheme? theme;\n",
      at: <String>["'package:fiber_app/theme/mobile.dart'"],
    );
  }

  Future<void> test_anAppThatNamesNoFamily() {
    newPubspecYamlFile(testPackageRootPath, pubspecYamlContent(name: 'test', dependencies: <String>['fiber_app']));
    return assertInFile(
      file: 'src/features/home/home_view.dart',
      code: "import 'package:fiber_app/theme/desktop.dart';\n\nBaseTheme? theme;\n",
    );
  }

  Future<void> test_aGeneratedFile() => assertInFile(
    file: 'gen/app/theme.g.dart',
    code: "import 'package:fiber_app/theme/desktop.dart';\n\nBaseTheme? theme;\n",
  );

  Future<void> test_aFileOfLibGenThatIsNotADotGFile() => assertInFile(
    file: 'gen/widgets/extra/custom.dart',
    code: "import 'package:fiber_app/theme/desktop.dart';\n\nBaseTheme? theme;\n",
  );

  Future<void> test_aFreezedFile() => assertInFile(
    file: 'src/features/home/home.freezed.dart',
    code: "import 'package:fiber_app/theme/desktop.dart';\n\nBaseTheme? theme;\n",
  );

  Future<void> test_aTest() async {
    // Arrange
    final test = newFile(
      '$testPackageRootPath/test/family_test.dart',
      "import 'package:fiber_app/theme/desktop.dart';\n\nBaseTheme? theme;\n",
    );

    // Assert
    await assertDiagnosticsInFile(test.path, const []);
  }

  Future<void> test_aToolOfBin() async {
    // Arrange
    final tool = newFile(
      '$testPackageRootPath/bin/tool.dart',
      "import 'package:fiber_app/theme/desktop.dart';\n\nBaseTheme? theme;\n",
    );

    // Assert
    await assertDiagnosticsInFile(tool.path, const []);
  }

  void test_theMessageNamesBothFamilies() {
    // Assert
    expect(ThemeOfProjectFamily.code.problemMessage, contains('{1} apps, and this app is made for {2}'));
    expect(ThemeOfProjectFamily.code.correctionMessage, contains("'package:fiber_app/theme/{2}.dart'"));
  }

  /// Writes a `pubspec.yaml` of an app made for [family].
  void _madeFor(String family) => newPubspecYamlFile(
    testPackageRootPath,
    '${pubspecYamlContent(name: 'test', dependencies: <String>['fiber_app'])}\nfiber:\n  family: $family\n',
  );
}
