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

import 'package:fiber_app_lints/src/rules/view/provider_builder_in_view.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ProviderBuilderInViewTest);
  });
}

@reflectiveTest
final class ProviderBuilderInViewTest extends AppRuleTest {
  static const String _code = '''
import 'package:fiber_app/fiber_app.dart';

Object build() => ProviderBuilder<int>(select: (provider) => provider);
''';

  @override
  void setUp() {
    rule = ProviderBuilderInView();
    super.setUp();
  }

  Future<void> test_inAView() =>
      assertInFile(file: 'tasks/tasks_view.dart', code: _code);

  Future<void> test_inAWidget() => assertInFile(
    file: 'tasks/widgets/total_tile.dart',
    code: _code,
    at: <String>['=> ^ProviderBuilder<int>^('],
  );

  Future<void> test_throughATypedef() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';

typedef CountBuilder = ProviderBuilder<int>;

Object build() => CountBuilder(select: (provider) => provider);
''';
    return assertInFile(
      file: 'tasks/widgets/total_tile.dart',
      code: code,
      at: <String>['=> ^CountBuilder^('],
    );
  }

  Future<void> test_throughADotShorthand() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';

ProviderBuilder<int> build() => .new(select: (provider) => provider);
''';
    return assertInFile(
      file: 'tasks/widgets/total_tile.dart',
      code: code,
      at: <String>['=> ^.new^('],
    );
  }

  Future<void> test_throughAPrefixedImport() {
    const code = '''
import 'package:fiber_app/fiber_app.dart' as fiber;

Object build() => fiber.ProviderBuilder<int>(select: (provider) => provider);
''';
    return assertInFile(
      file: 'tasks/widgets/total_tile.dart',
      code: code,
      at: <String>['=> ^fiber.ProviderBuilder<int>^('],
    );
  }

  Future<void> test_aClassOfTheSameName() => assertInFile(
    file: 'tasks/widgets/total_tile.dart',
    code: '''
final class ProviderBuilder {
  const ProviderBuilder();
}

Object build() => ProviderBuilder();
''',
  );

  Future<void> test_elsewhere() => assertInFile(
    file: 'shell/boot.dart',
    code: _code,
    at: <String>['=> ^ProviderBuilder<int>^('],
  );

  Future<void> test_aPartOfAViewAndATearOff() {
    newFile(
      '$testPackageLibPath/tasks/tasks_view.dart',
      "import 'package:fiber_app/fiber_app.dart';\n\npart 'tasks_body.dart';\n",
    );
    newFile('$testPackageLibPath/tasks/tasks_body.dart', '''
part of 'tasks_view.dart';

Object build() => ProviderBuilder<int>(select: (provider) => provider);
''');
    return assertInFile(
      file: 'tasks/widgets/total_tile.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

Object make() => ProviderBuilder<int>.new;
''',
      at: <String>['=> ^ProviderBuilder<int>^.new'],
    ).then(
      (_) => assertInFile(
        file: 'tasks/tasks_body.dart',
        code: '''
part of 'tasks_view.dart';

Object build() => ProviderBuilder<int>(select: (provider) => provider);
''',
      ),
    );
  }
}
