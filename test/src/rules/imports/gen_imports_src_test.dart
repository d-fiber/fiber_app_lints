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

import 'package:fiber_app_lints/src/rules/imports/gen_imports_src.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(GenImportsSrcTest);
  });

  test('tells a URI that leads into lib/src from one that does not', () {
    // Arrange
    const path = 'lib/gen/widgets/button/button.g.dart';

    // Act
    final reads = <bool>[
      GenImportsSrc.isSourceUri(uri: 'package:app/src/common/money.dart', path: path, package: 'app'),
      GenImportsSrc.isSourceUri(uri: '../../../src/common/money.dart', path: path, package: 'app'),
      GenImportsSrc.isSourceUri(uri: 'package:app/gen/theme/theme.g.dart', path: path, package: 'app'),
      GenImportsSrc.isSourceUri(uri: '../../theme/theme.g.dart', path: path, package: 'app'),
      GenImportsSrc.isSourceUri(uri: 'package:shared/src/money.dart', path: path, package: 'app'),
      GenImportsSrc.isSourceUri(uri: 'dart:core', path: path, package: 'app'),
    ];

    // Assert
    expect(reads, <bool>[true, true, false, false, false, false]);
  });
}

@reflectiveTest
final class GenImportsSrcTest extends AppRuleTest {
  static const String _money = 'final class Money {}\n';

  @override
  void setUp() {
    rule = GenImportsSrc();
    super.setUp();
    newFile('$testPackageLibPath/src/common/money.dart', _money);
    newFile('$testPackageLibPath/gen/theme/theme.g.dart', 'final class Theme {}\n');
  }

  Future<void> test_aRelativeImportOfSrcInGen() => assertInFile(
    file: 'gen/widgets/button/button.g.dart',
    code: "import '../../../src/common/money.dart';\n\nMoney? money;\n",
    at: <String>["'../../../src/common/money.dart'"],
  );

  Future<void> test_aPackageImportOfSrcInGen() => assertInFile(
    file: 'gen/widgets/button/button.g.dart',
    code: "import 'package:test/src/common/money.dart';\n\nMoney? money;\n",
    at: <String>["'package:test/src/common/money.dart'"],
  );

  Future<void> test_anExportOfSrcInAHandWrittenFileOfGen() => assertInFile(
    file: 'gen/widgets/widgets.dart',
    code: "export '../../src/common/money.dart';\n",
    at: <String>["'../../src/common/money.dart'"],
  );

  Future<void> test_anImportOfGenInGen() => assertInFile(
    file: 'gen/widgets/button/button.g.dart',
    code: "import '../../theme/theme.g.dart';\n\nTheme? theme;\n",
  );

  Future<void> test_anImportOfSrcInSrc() => assertInFile(
    file: 'src/features/home/home_view.dart',
    code: "import '../../common/money.dart';\n\nMoney? money;\n",
  );

  Future<void> test_anImportOfAnotherPackageInGen() => assertInFile(
    file: 'gen/widgets/button/button.g.dart',
    code: "import 'package:fiber_app/fiber_app.dart';\n\nMoney? money;\n",
  );
}
