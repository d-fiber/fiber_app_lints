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
import 'package:fiber_app_lints/src/fixes/feature/write_view_name_in_snake_case.dart';
import 'package:fiber_app_lints/src/rules/feature/navigator_view_name_format.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() => defineReflectiveSuite(() => defineReflectiveTests(NavigatorViewNameFormatTest));

@reflectiveTest
final class NavigatorViewNameFormatTest extends AppRuleTest {
  static const String _file = 'src/features/shop/cart_review/cart_review_view.dart';

  @override
  void setUp() {
    rule = NavigatorViewNameFormat();
    super.setUp();
  }

  String _viewNamed({required String name, String annotation = 'NavigatorView', String import = ''}) =>
      "import 'package:fiber_app/mobile.dart'$import;\n${source('''
@$annotation(name: $name)
final class CartReviewView extends StatelessWidget {
  const CartReviewView();
}
''')}";

  Future<void> test_snakeCase() => assertInFile(
    file: _file,
    code: _viewNamed(name: "'cart_review'"),
  );

  Future<void> test_oneWord() => assertInFile(
    file: _file,
    code: _viewNamed(name: "'cart'"),
  );

  Future<void> test_digitsInAWord() => assertInFile(
    file: _file,
    code: _viewNamed(name: "'step_2_of_3'"),
  );

  Future<void> test_camelCase() => assertInFile(
    file: _file,
    code: _viewNamed(name: "'cartReview'"),
    at: <String>["'cartReview'"],
  );

  Future<void> test_pascalCase() => assertInFile(
    file: _file,
    code: _viewNamed(name: "'CartReview'"),
    at: <String>["'CartReview'"],
  );

  Future<void> test_kebabCase() => assertInFile(
    file: _file,
    code: _viewNamed(name: "'cart-review'"),
    at: <String>["'cart-review'"],
  );

  Future<void> test_twoUnderscores() => assertInFile(
    file: _file,
    code: _viewNamed(name: "'cart__review'"),
    at: <String>["'cart__review'"],
  );

  Future<void> test_aTrailingUnderscore() => assertInFile(
    file: _file,
    code: _viewNamed(name: "'cart_'"),
    at: <String>["'cart_'"],
  );

  Future<void> test_startsWithADigit() => assertInFile(
    file: _file,
    code: _viewNamed(name: "'2fa'"),
    at: <String>["'2fa'"],
  );

  Future<void> test_aReservedWord() => assertInFile(
    file: _file,
    code: _viewNamed(name: "'switch'"),
    at: <String>["'switch'"],
  );

  Future<void> test_throughAPrefix() => assertInFile(
    file: _file,
    code: _viewNamed(name: "'cartReview'", annotation: 'nav.NavigatorView', import: ' as nav'),
    at: <String>["'cartReview'"],
  );

  Future<void> test_anotherAnnotation() => assertInFile(
    file: _file,
    code: source('''
@Screen(name: 'cartReview')
final class CartReviewView extends StatelessWidget {
  const CartReviewView();
}

final class Screen {
  const Screen({required String name});
}
'''),
  );

  Future<void> test_aNameThatIsNotALiteral() => assertInFile(
    file: _file,
    code: "${_viewNamed(name: '_name')}\nconst String _name = 'cartReview';\n",
  );

  Future<void> test_theFixWritesSnakeCase() async {
    // Arrange
    final fixed = await _fixed("'cartReview'");

    // Assert
    expect(fixed, _viewNamed(name: "'cart_review'"));
  }

  Future<void> test_theFixKeepsTheWordsOfAnAcronym() async {
    // Arrange
    final fixed = await _fixed("'openURL2'");

    // Assert
    expect(fixed, _viewNamed(name: "'open_url2'"));
  }

  Future<void> test_theFixLeavesANameStartingWithADigit() async {
    // Arrange
    final fixed = await _fixed("'2fa'");

    // Assert
    expect(fixed, _viewNamed(name: "'2fa'"));
  }

  Future<void> test_theFixedFileIsClean() async {
    // Arrange
    final fixed = await _fixed('"draftEditor"');

    // Act
    final path = newFile('$testPackageLibPath/$_file', fixed).path;

    // Assert
    await assertDiagnosticsInFile(path, const <ExpectedDiagnostic>[]);
  }

  Future<String> _fixed(String name) async {
    final code = _viewNamed(name: name);
    final path = newFile('$testPackageLibPath/$_file', code).path;
    final unit = await resolveFile(path);
    final library = await unit.session.getResolvedLibraryContaining(path);
    final edits = <SourceEdit>[];
    for (final diagnostic in unit.diagnostics.where((found) => found.diagnosticCode == NavigatorViewNameFormat.code)) {
      final producer = WriteViewNameInSnakeCase(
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
    return SourceEdit.applySequence(code, edits);
  }
}
