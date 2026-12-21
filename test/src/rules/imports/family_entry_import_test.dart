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

import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_testing/utilities/utilities.dart';
import 'package:fiber_app_lints/src/fixes/imports/import_family_entry.dart';
import 'package:fiber_app_lints/src/rules/imports/family_entry_import.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(FamilyEntryImportTest);
  });

  group('FamilyEntryImport.familyOfEntry', () {
    test('names the family of each entry library', () {
      // Act
      final families = <String?>[
        for (final family in <String>['mobile', 'desktop', 'web'])
          FamilyEntryImport.familyOfEntry(FamilyEntryImport.entryOf(family)),
      ];

      // Assert
      expect(families, <String>['mobile', 'desktop', 'web']);
    });

    test('names no family for another library', () {
      // Act
      final families = <String?>[
        FamilyEntryImport.familyOfEntry('package:fiber_app/fiber_app.dart'),
        FamilyEntryImport.familyOfEntry('package:fiber_app/strings.dart'),
        FamilyEntryImport.familyOfEntry('package:fiber_app/theme/mobile.dart'),
        FamilyEntryImport.familyOfEntry('package:fiber_app/tv.dart'),
        FamilyEntryImport.familyOfEntry('mobile.dart'),
      ];

      // Assert
      expect(families, everyElement(isNull));
    });
  });
}

@reflectiveTest
final class FamilyEntryImportTest extends AppRuleTest {
  static const String _file = 'src/features/home/home_view.dart';

  @override
  void setUp() {
    rule = FamilyEntryImport();
    super.setUp();
    newPackage('fiber_app')
      ..addFile('lib/fiber_app.dart', 'final class AppRoot {}\n')
      ..addFile('lib/strings.dart', 'final class Format {}\n')
      ..addFile('lib/mobile.dart', 'final class App {}\n\nfinal class BaseTheme {}\n')
      ..addFile('lib/desktop.dart', 'final class Desktop {}\n\nfinal class BaseTheme {}\n')
      ..addFile('lib/web.dart', 'final class Web {}\n\nfinal class BaseTheme {}\n');
    _madeFor('mobile');
  }

  Future<void> test_theEntryOfTheFamily() =>
      assertInFile(file: _file, code: "import 'package:fiber_app/mobile.dart';\n\nApp? app;\n");

  Future<void> test_theEntryOfAnotherFamily() => assertInFile(
    file: _file,
    code: "import 'package:fiber_app/desktop.dart';\n\nDesktop? app;\n",
    at: <String>["'package:fiber_app/desktop.dart'"],
  );

  Future<void> test_theWebEntryInAMobileApp() => assertInFile(
    file: _file,
    code: "import 'package:fiber_app/web.dart';\n\nWeb? app;\n",
    at: <String>["'package:fiber_app/web.dart'"],
  );

  Future<void> test_anExportOfAnotherFamily() => assertInFile(
    file: _file,
    code: "export 'package:fiber_app/web.dart';\n",
    at: <String>["'package:fiber_app/web.dart'"],
  );

  Future<void> test_twoEntriesOfOtherFamilies() => assertInFile(
    file: _file,
    code:
        "import 'package:fiber_app/desktop.dart';\nimport 'package:fiber_app/web.dart';\n\nDesktop? app;\nWeb? web;\n",
    at: <String>["'package:fiber_app/desktop.dart'", "'package:fiber_app/web.dart'"],
  );

  Future<void> test_twoEntriesWithTheOneOfTheFamily() => assertInFile(
    file: _file,
    code: "import 'package:fiber_app/desktop.dart' show Desktop;\nimport 'package:fiber_app/mobile.dart';\n\nApp? app;\nDesktop? desktop;\n",
    at: <String>["'package:fiber_app/desktop.dart'"],
  );

  Future<void> test_aConditionalImport() => assertInFile(
    file: _file,
    code:
        "import 'package:fiber_app/mobile.dart'\n    if (dart.library.js_interop) 'package:fiber_app/web.dart';\n\n"
        'BaseTheme? theme;\n',
    at: <String>["'package:fiber_app/web.dart'"],
  );

  Future<void> test_aDesktopApp() {
    _madeFor('desktop');
    return assertInFile(
      file: _file,
      code: "import 'package:fiber_app/mobile.dart';\n\nApp? app;\n",
      at: <String>["'package:fiber_app/mobile.dart'"],
    );
  }

  Future<void> test_theLibrariesOfFiberApp6() =>
      assertInFile(file: _file, code: "import 'package:fiber_app/fiber_app.dart';\n\nAppRoot? app;\n");

  Future<void> test_theStringsLibrary() => assertInFile(
    file: _file,
    code: "import 'package:fiber_app/mobile.dart';\nimport 'package:fiber_app/strings.dart';\n\nApp? app;\nFormat? format;\n",
  );

  Future<void> test_anAppThatNamesNoFamily() {
    newPubspecYamlFile(testPackageRootPath, pubspecYamlContent(name: 'test', dependencies: <String>['fiber_app']));
    return assertInFile(file: _file, code: "import 'package:fiber_app/desktop.dart';\n\nDesktop? app;\n");
  }

  Future<void> test_anAppOfAnUnknownFamily() {
    _madeFor('Mobile');
    return assertInFile(file: _file, code: "import 'package:fiber_app/desktop.dart';\n\nDesktop? app;\n");
  }

  Future<void> test_aGeneratedFile() =>
      assertInFile(file: 'gen/app/theme.g.dart', code: "import 'package:fiber_app/desktop.dart';\n\nDesktop? app;\n");

  Future<void> test_aTest() async {
    // Arrange
    final test = newFile(
      '$testPackageRootPath/test/family_test.dart',
      "import 'package:fiber_app/desktop.dart';\n\nDesktop? app;\n",
    );

    // Assert
    await assertDiagnosticsInFile(test.path, const []);
  }

  void test_theMessageNamesTheEntryToImport() {
    // Assert
    expect(FamilyEntryImport.code.problemMessage, contains('{1} apps, and this app is made for {2}'));
    expect(FamilyEntryImport.code.correctionMessage, contains("'package:fiber_app/{2}.dart'"));
  }

  Future<void> test_theFixWritesTheEntryOfTheFamily() async {
    // Arrange
    const code = "import 'package:fiber_app/desktop.dart';\n\nBaseTheme? theme;\n";

    // Act
    final fixed = await _fixed(code);

    // Assert
    expect(fixed, "import 'package:fiber_app/mobile.dart';\n\nBaseTheme? theme;\n");
  }

  Future<void> test_theFixKeepsThePrefixAndTheCombinators() async {
    // Arrange
    const code = "import 'package:fiber_app/web.dart' as fiber show BaseTheme;\n\nfiber.BaseTheme? theme;\n";

    // Act
    final fixed = await _fixed(code);

    // Assert
    expect(fixed, "import 'package:fiber_app/mobile.dart' as fiber show BaseTheme;\n\nfiber.BaseTheme? theme;\n");
  }

  Future<void> test_theFixRemovesASecondEntry() async {
    // Arrange
    const code = "import 'package:fiber_app/desktop.dart';\nimport 'package:fiber_app/mobile.dart';\n\nApp? app;\n";

    // Act
    final fixed = await _fixed(code);

    // Assert
    expect(fixed, "import 'package:fiber_app/mobile.dart';\n\nApp? app;\n");
  }

  Future<void> test_theFixRewritesAnEntryOfAnotherPrefix() async {
    // Arrange
    const code =
        "import 'package:fiber_app/desktop.dart' as desktop;\nimport 'package:fiber_app/mobile.dart';\n\n"
        'desktop.BaseTheme? theme;\nApp? app;\n';

    // Act
    final fixed = await _fixed(code);

    // Assert
    expect(fixed, contains("import 'package:fiber_app/mobile.dart' as desktop;\n"));
  }

  Future<void> test_theFixRewritesAConditionalImport() async {
    // Arrange
    const code =
        "import 'package:fiber_app/mobile.dart'\n    if (dart.library.js_interop) 'package:fiber_app/web.dart';\n\n"
        'BaseTheme? theme;\n';

    // Act
    final fixed = await _fixed(code);

    // Assert
    expect(fixed, contains("if (dart.library.js_interop) 'package:fiber_app/mobile.dart';"));
  }

  Future<void> test_theFixedFileIsClean() async {
    // Arrange
    final fixed = await _fixed("import 'package:fiber_app/desktop.dart';\n\nBaseTheme? theme;\n");

    // Act
    final path = newFile('$testPackageLibPath/$_file', fixed).path;

    // Assert
    await assertDiagnosticsInFile(path, const []);
  }

  Future<void> test_theFixWritesNothingWithoutAFamily() async {
    // Arrange
    const code = "import 'package:fiber_app/desktop.dart';\n\nBaseTheme? theme;\n";
    final path = newFile('$testPackageLibPath/$_file', code).path;
    final unit = await resolveFile(path);
    getFile('$testPackageRootPath/pubspec.yaml')
        .writeAsStringSync(pubspecYamlContent(name: 'test', dependencies: <String>['fiber_app']));

    // Act
    final edits = await _editsOf(unit);

    // Assert
    expect(edits, isEmpty);
  }

  /// [code], written in [_file], once the fix of each of its diagnostics is
  /// applied.
  Future<String> _fixed(String code) async {
    final path = newFile('$testPackageLibPath/$_file', code).path;
    final edits = await _editsOf(await resolveFile(path));
    edits.sort((first, second) => second.offset.compareTo(first.offset));
    return SourceEdit.applySequence(code, edits);
  }

  /// The edits of the fix of each diagnostic of [unit].
  Future<List<SourceEdit>> _editsOf(ResolvedUnitResult unit) async {
    final library = await unit.session.getResolvedLibraryContaining(unit.path);
    final edits = <SourceEdit>[];
    for (final diagnostic in unit.diagnostics.where((found) => found.diagnosticCode == FamilyEntryImport.code)) {
      final producer = ImportFamilyEntry(
        context: CorrectionProducerContext.createResolved(
          libraryResult: library as ResolvedLibraryResult,
          unitResult: unit,
          selectionOffset: diagnostic.offset,
          selectionLength: diagnostic.length,
        ),
      );
      final builder = ChangeBuilder(session: unit.session);
      await producer.compute(builder);
      for (final fileEdit in builder.sourceChange.edits) {
        edits.addAll(fileEdit.edits);
      }
    }
    return edits;
  }

  /// Writes a `pubspec.yaml` of an app made for [family].
  void _madeFor(String family) => newPubspecYamlFile(
    testPackageRootPath,
    '${pubspecYamlContent(name: 'test', dependencies: <String>['fiber_app'])}\nfiber:\n  family: $family\n',
  );
}
