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

import 'package:fiber_app_lints/src/rules/assets/no_hardcoded_asset.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoHardcodedAssetTest);
  });
}

@reflectiveTest
final class NoHardcodedAssetTest extends AppRuleTest {
  @override
  void setUp() {
    rule = NoHardcodedAsset();
    super.setUp();
  }

  Future<void> test_imagePath() async {
    // Arrange
    final code = source(
      "const image = Image.asset('assets/images/empty.png');",
    );

    // Assert
    await assertDiagnostics(code, [
      at(code: code, literal: "'assets/images/empty.png'"),
    ]);
  }

  Future<void> test_pathBuiltWithAValue() async {
    // Arrange
    const code = r'''
String icon(String name) => 'assets/icons/$name.svg';
''';

    // Assert
    await assertDiagnostics(code, [
      at(code: code, literal: r"'assets/icons/$name.svg'"),
    ]);
  }

  Future<void> test_pathOutsideAWidget() async {
    // Arrange
    const code = "const path = 'assets/strings.csv';\n";

    // Assert
    await assertDiagnostics(code, [
      at(code: code, literal: "'assets/strings.csv'"),
    ]);
  }

  Future<void> test_otherStrings() async {
    // Arrange
    const code = r'''
const name = 'my assets/images';
String label(String path) => '$path/assets/x.png';
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_generatedFile() async {
    // Arrange
    final file = newFile(
      '$testPackageLibPath/gen/assets.g.dart',
      "const String empty = 'assets/images/empty.png';\n",
    );

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_testFile() async {
    // Arrange
    final file = newFile(
      '$testPackageRootPath/test/assets_test.dart',
      "const path = 'assets/images/empty.png';\n",
    );

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_messageShowsThePathWithoutItsQuotes() async {
    // Arrange
    const code = r"""
const raw = r'assets/images/raw.png';
const long = '''assets/images/long.png''';
""";

    // Assert
    await assertDiagnostics(code, [
      lint(
        code.indexOf("r'assets"),
        "r'assets/images/raw.png'".length,
        messageContainsAll: [
          _startingWith("'assets/images/raw.png' is the path"),
        ],
      ),
      lint(
        code.indexOf("'''assets"),
        "'''assets/images/long.png'''".length,
        messageContainsAll: [
          _startingWith("'assets/images/long.png' is the path"),
        ],
      ),
    ]);
  }

  Future<void> test_adjacentStringsOnce() async {
    // Arrange
    const code = "const path = 'ass' 'ets/images/empty.png';\n";

    // Assert
    await assertDiagnostics(code, [
      lint(
        code.indexOf("'ass'"),
        "'ass' 'ets/images/empty.png'".length,
        messageContainsAll: [
          _startingWith("'assets/images/empty.png' is the path"),
        ],
      ),
    ]);
  }

  Future<void> test_windowsSeparators() async {
    // Arrange
    const code =
        r"const path = 'assets\\images\\empty.png';"
        '\n';

    // Assert
    await assertDiagnostics(code, [
      at(code: code, literal: r"'assets\\images\\empty.png'"),
    ]);
  }

  /// A message that starts with [text].
  Pattern _startingWith(String text) => RegExp('^${RegExp.escape(text)}');

  Future<void> test_theUriOfADirective() async {
    // Arrange
    newFile('$testPackageLibPath/assets/names.dart', 'const int count = 0;\n');
    final file = newFile(
      '$testPackageLibPath/main.dart',
      "import 'assets/names.dart';\n\nconst int total = count;\n",
    );

    // Assert
    await assertDiagnosticsInFile(file.path, []);
  }

  Future<void> test_aPathBehindADotOrASlash() async {
    // Arrange
    final code = source('''
const a = Image.asset('./assets/a.png');
const b = Image.asset('/assets/b.png');
const c = Image.asset('packages/tasks/assets/c.png');
const d = 'my_assets/d.png';
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, literal: "'./assets/a.png'"),
      at(code: code, literal: "'/assets/b.png'"),
    ]);
  }
}
