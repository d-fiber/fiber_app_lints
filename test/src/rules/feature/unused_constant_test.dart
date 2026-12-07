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

import 'package:fiber_app_lints/src/fixes/feature/remove_unused_constant.dart';
import 'package:fiber_app_lints/src/rules/feature/unused_constant.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnusedConstantTest);
  });
}

/// The file of a view.
const String _view = 'src/features/settings/settings_view.dart';

@reflectiveTest
final class UnusedConstantTest extends AppRuleTest {
  @override
  void setUp() {
    rule = UnusedConstant();
    super.setUp();
  }

  /// A view that reads [read], after [constants].
  String view({required String constants, String read = "''"}) => source('''
$constants
final class SettingsView extends StatelessWidget {
  const SettingsView();

  String get label => $read;
}
''');

  Future<void> test_unused() => assertInFile(
    file: _view,
    code: view(constants: "const String title = 'Settings';\n"),
    at: <String>['const String ^title^ ='],
  );

  Future<void> test_usedInItsFile() => assertInFile(
    file: _view,
    code: view(constants: "const String title = 'Settings';\n", read: 'title'),
  );

  Future<void> test_usedByAnotherConstant() => assertInFile(
    file: _view,
    code: view(
      constants:
          "const String name = 'Settings';\nconst String _title = name;\n",
      read: '_title',
    ),
  );

  Future<void> test_usedInAnotherFile() {
    newFile(
      '$testPackageLibPath/src/features/tasks/tasks_view.dart',
      "import '../settings/settings_view.dart';\n\n"
          'final String label = title;\n',
    );
    return assertInFile(
      file: _view,
      code: view(constants: "const String title = 'Settings';\n"),
    );
  }

  Future<void> test_exported() {
    newFile(
      '$testPackageLibPath/src/features/screens.dart',
      "export 'settings/settings_view.dart';\n",
    );
    return assertInFile(
      file: _view,
      code: view(constants: "const String title = 'Settings';\n"),
    );
  }

  Future<void> test_usedOnlyInTests() {
    newFile(
      '$testPackageRootPath/test/settings_view_test.dart',
      "import 'package:test/$_view';\n\nfinal String label = title;\n",
    );
    return assertInFile(
      file: _view,
      code: view(constants: "const String title = 'Settings';\n"),
      at: <String>['const String ^title^ ='],
    );
  }

  Future<void> test_namedOnlyInACommentOrAString() {
    newFile(
      '$testPackageLibPath/src/features/tasks/tasks_view.dart',
      "// title\nconst String name = 'title';\n",
    );
    return assertInFile(
      file: _view,
      code: view(constants: "const String title = 'Settings';\n"),
      at: <String>['const String ^title^ ='],
    );
  }

  Future<void> test_privateIsLeftToDart() => assertInFile(
    file: _view,
    code: view(constants: "const String _title = 'Settings';\n"),
  );

  Future<void> test_aVariableIsNotAConstant() => assertInFile(
    file: _view,
    code: view(constants: 'int count = 0;\n'),
  );

  Future<void> test_oneOfSeveralVariables() => assertInFile(
    file: _view,
    code: view(
      constants: 'const int first = 1, second = 2;\n',
      read: '"\$first"',
    ),
    at: <String>['^second^ = 2'],
  );

  Future<void> test_widgetsAndProviders() async {
    await assertInFile(
      file: 'src/features/tasks/widgets/task_tile.dart',
      code: 'const double gap = 8;\n',
      at: <String>['const double ^gap^ ='],
    );
    await assertInFile(
      file: 'src/features/tasks/tasks_provider.dart',
      code: 'const int pageSize = 20;\n',
      at: <String>['const int ^pageSize^ ='],
    );
  }

  Future<void> test_aPartUsedByItsLibrary() {
    newFile(
      '$testPackageLibPath/$_view',
      source('''
part 'settings_tabs.dart';

final class SettingsView extends StatelessWidget {
  const SettingsView();

  int get tab => first;
}
'''),
    );
    return assertInFile(
      file: 'src/features/settings/settings_tabs.dart',
      code:
          "part of 'settings_view.dart';\n\nconst int first = 0;\n"
          'const int last = 1;\n',
      at: <String>['const int ^last^ ='],
    );
  }

  Future<void> test_outsideTheScreens() => assertInFile(
    file: 'src/common/spacing.dart',
    code: 'const double gap = 8;\n',
  );

  Future<void> test_aGeneratedFile() => assertInFile(
    file: 'src/features/settings/settings_view.g.dart',
    code: 'const double gap = 8;\n',
  );

  Future<void> test_fixRemovesTheDeclaration() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: view(
        constants: '''
const double _gap = 8;

/// The title.
@Deprecated('Use S.settings.title')
const String title = 'Settings';

const int _pageSize = 20;
''',
        read: r"'$_gap $_pageSize'",
      ),
      at: <String>['const String ^title^ ='],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: RemoveUnusedConstant.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      view(
        constants: '''
const double _gap = 8;

const int _pageSize = 20;
''',
        read: r"'$_gap $_pageSize'",
      ),
    );
  }

  Future<void> test_fixRemovesTheLastDeclarationOfTheFile() async {
    // Arrange
    const file = 'src/features/tasks/tasks_provider.dart';
    await assertInFile(
      file: file,
      code: 'enum Tab { general }\n\nconst int pageSize = 20;\n',
      at: <String>['const int ^pageSize^ ='],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: RemoveUnusedConstant.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], 'enum Tab { general }\n');
  }

  Future<void> test_fixRemovesOneOfSeveralVariables() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: view(
        constants: 'const int first = 1, second = 2, third = 3;\n',
        read: r"'$first $third'",
      ),
      at: <String>['^second^ = 2'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: RemoveUnusedConstant.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      view(
        constants: 'const int first = 1, third = 3;\n',
        read: r"'$first $third'",
      ),
    );
  }

  Future<void> test_fixRemovesTheLastOfSeveralVariables() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: view(
        constants: 'const int first = 1, second = 2;\n',
        read: r"'$first'",
      ),
      at: <String>['^second^ = 2'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: RemoveUnusedConstant.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      view(constants: 'const int first = 1;\n', read: r"'$first'"),
    );
  }
}
