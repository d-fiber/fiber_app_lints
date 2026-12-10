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
import 'package:fiber_app_lints/src/fixes/theme/remove_override.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_override_only_required.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/theme_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ThemeOverrideOnlyRequiredTest);
  });
}

/// `interaction.dart` with [members] in `Interaction`.
String _interaction(String members) =>
    "import 'package:fiber_app/theme/mobile.dart';\n\n"
    'final class Interaction extends FiberInteraction {\n  const Interaction();\n\n$members}\n';

@reflectiveTest
final class ThemeOverrideOnlyRequiredTest extends ThemeRuleTest {
  @override
  void setUp() {
    rule = ThemeOverrideOnlyRequired();
    super.setUp();
  }

  Future<void> test_theTheme() => assertThemeIsClean();

  Future<void> test_anOverrideOfAValueWithADefault() => assertInFile(
    file: themeFile('interaction.dart'),
    code: _interaction('  @override\n  Color get pressed => brandAt(0.16);\n'),
    at: <String>['^@override^\n  Color get pressed'],
  );

  Future<void> test_anOverrideOfARequiredValue() => assertInFile(
    file: themeFile('fonts.dart'),
    code:
        "import 'package:fiber_app/theme/mobile.dart';\n\n"
        'final class Fonts extends FiberFonts {\n  const Fonts();\n\n'
        '  @override\n  ThemeFontFamily get family => FontFamily.inter;\n}\n',
  );

  Future<void> test_aValueWithADefaultWrittenWithoutOverride() =>
      assertInFile(file: themeFile('interaction.dart'), code: _interaction('  Color get pressed => brandAt(0.16);\n'));

  Future<void> test_aFileOutsideTheTheme() => assertInFile(
    file: 'src/common/extensions/touch.dart',
    code:
        "import 'package:fiber_app/theme/mobile.dart';\n\n"
        'final class Touch extends FiberInteraction {\n  const Touch();\n\n'
        '  @override\n  Color get pressed => brandAt(0.16);\n}\n',
  );

  Future<void> test_theFixRemovesTheOverride() async {
    // Arrange
    final code = _interaction(
      '  @override\n  double get scrollbarThickness => 4;\n\n  @override\n  Color get pressed => brandAt(0.16);\n',
    );
    final path = newFile('$testPackageLibPath/${themeFile('interaction.dart')}', code).path;
    final unit = await resolveFile(path);
    final library = await unit.session.getResolvedLibraryContaining(path);
    final edits = <SourceEdit>[];

    // Act
    for (final diagnostic in unit.diagnostics.where(
      (found) => found.diagnosticCode == ThemeOverrideOnlyRequired.code,
    )) {
      final producer = RemoveOverride(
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
    expect(fixed, _interaction('  double get scrollbarThickness => 4;\n\n  Color get pressed => brandAt(0.16);\n'));
    newFile(path, fixed);
    await assertDiagnosticsInFile(path, const <ExpectedDiagnostic>[]);
  }
}
