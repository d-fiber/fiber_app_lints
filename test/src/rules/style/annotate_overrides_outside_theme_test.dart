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
// `ExpectedDiagnostic` is not exported by the public library.
// ignore: implementation_imports
import 'package:analyzer_testing/src/analysis_rule/pub_package_resolution.dart' show ExpectedDiagnostic;
import 'package:fiber_app_lints/src/fixes/style/add_override.dart';
import 'package:fiber_app_lints/src/rules/style/annotate_overrides_outside_theme.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AnnotateOverridesOutsideThemeTest);
  });
}

/// A shape and a square that overrides its [members].
String _square(String members) =>
    'abstract class Shape {\n  double get area => 0;\n\n  int sides = 0;\n\n  void draw() => sides;\n}\n\n'
    'final class Square extends Shape {\n$members}\n';

@reflectiveTest
final class AnnotateOverridesOutsideThemeTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = AnnotateOverridesOutsideTheme();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_overridesWithoutAnnotation() => assertInFile(
    file: 'src/common/extensions/square.dart',
    code: _square('  double get area => 4;\n\n  int sides = 4;\n\n  void draw() {}\n'),
    at: <String>['get ^area^ => 4', 'int ^sides^ = 4', 'void ^draw^() {}'],
  );

  Future<void> test_overridesWithAnnotation() => assertInFile(
    file: 'src/common/extensions/square.dart',
    code: _square('  @override\n  double get area => 4;\n\n  @override\n  void draw() {}\n\n  double get side => 2;\n'),
  );

  Future<void> test_aRequiredValueOfTheThemeWithoutAnnotation() => assertInFile(
    file: themeFile('fonts.dart'),
    code:
        "import 'package:fiber_app/theme/mobile.dart';\n\n"
        'final class Fonts extends FiberFonts {\n  const Fonts();\n\n'
        '  ThemeFontFamily get family => FontFamily.inter;\n}\n',
    at: <String>['get ^family^ =>'],
  );

  Future<void> test_aValueWithADefaultOutsideTheTheme() => assertInFile(
    file: 'src/common/extensions/touch.dart',
    code:
        "import 'package:fiber_app/theme/mobile.dart';\n\n"
        'final class Touch extends FiberInteraction {\n  const Touch();\n\n'
        '  Color get pressed => brandAt(0.16);\n}\n',
    at: <String>['get ^pressed^ =>'],
  );

  Future<void> test_theFixAddsTheAnnotation() async {
    // Arrange
    final code = _square('  /// The area.\n  double get area => 4;\n\n  void draw() {}\n');
    final path = newFile('$testPackageLibPath/src/common/extensions/square.dart', code).path;
    final unit = await resolveFile(path);
    final library = await unit.session.getResolvedLibraryContaining(path);
    final edits = <SourceEdit>[];

    // Act
    for (final diagnostic in unit.diagnostics.where(
      (found) => found.diagnosticCode == AnnotateOverridesOutsideTheme.code,
    )) {
      final producer = AddOverride(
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
    edits.sort((first, second) => second.offset.compareTo(first.offset));
    final fixed = SourceEdit.applySequence(code, edits);

    // Assert
    expect(fixed, _square('  /// The area.\n  @override\n  double get area => 4;\n\n  @override\n  void draw() {}\n'));
    newFile(path, fixed);
    await assertDiagnosticsInFile(path, const <ExpectedDiagnostic>[]);
  }
}
