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

import 'package:fiber_app_lints/src/fixes/feature/move_constants_to_top.dart';
import 'package:fiber_app_lints/src/rules/feature/constants_at_top.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ConstantsAtTopTest);
  });
}

/// The file of a view.
const String _view = 'src/features/settings/settings_view.dart';

/// The view of [_view].
const String _settingsView = '''
final class SettingsView extends StatelessWidget {
  const SettingsView();
}
''';

@reflectiveTest
final class ConstantsAtTopTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ConstantsAtTop();
    super.setUp();
  }

  Future<void> test_constantsAfterTheImports() => assertInFile(
    file: _view,
    code: source('''
const double _gap = 8;
final List<int> _sizes = <int>[1, 2];

$_settingsView'''),
  );

  Future<void> test_aConstantBelowTheView() => assertInFile(
    file: _view,
    code: source('''
$_settingsView
const double _gap = 8;
'''),
    at: <String>['const double ^_gap^ ='],
  );

  Future<void> test_everyConstantBelowAnotherDeclaration() => assertInFile(
    file: 'src/features/tasks/widgets/task_list.dart',
    code: source('''
const double _gap = 8;

extension on int {
  int get twice => this * 2;
}

const int _first = 1, _second = 2;

final class TaskList extends StatelessWidget {
  const TaskList();
}

final String _title = 'Tasks';
'''),
    at: <String>['const int ^_first^ =', "final String ^_title^ = 'Tasks'"],
  );

  Future<void> test_aProvider() => assertInFile(
    file: 'src/features/settings/settings_provider.dart',
    code: '''
enum SettingsTab { general }

const int _pageSize = 20;
''',
    at: <String>['const int ^_pageSize^ ='],
  );

  Future<void> test_aPartOfTheView() {
    // Arrange
    newFile(
      '$testPackageLibPath/$_view',
      source("part 'settings_tabs.dart';\n\n$_settingsView"),
    );

    // Assert
    return assertInFile(
      file: 'src/features/settings/settings_tabs.dart',
      code: '''
part of 'settings_view.dart';

enum _Tab { general }

const _Tab _first = _Tab.general;
''',
      at: <String>['const _Tab ^_first^ ='],
    );
  }

  Future<void> test_aGeneratedFile() => assertInFile(
    file: 'src/features/settings/settings_view.g.dart',
    code: 'enum _Tab { general }\n\nconst _Tab _first = _Tab.general;\n',
  );

  Future<void> test_aFileOutsideTheScreens() => assertInFile(
    file: 'src/common/spacing.dart',
    code: 'enum Spacing { small }\n\nconst double gap = 8;\n',
  );

  Future<void> test_aTest() async {
    // Arrange
    final file = newFile(
      '$testPackageRootPath/test/settings/settings_view.dart',
      'enum Tab { general }\n\nconst double gap = 8;\n',
    );

    // Assert
    await assertDiagnosticsInFile(file.path, []);
  }

  Future<void> test_fixMovesAfterTheImports() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: source('''
$_settingsView
/// The space between two rows.
@Deprecated('Use the theme')
const double _gap = 8;

final class _Unused {}

const int _first = 1, _second = 2;
'''),
      at: <String>['const double ^_gap^ =', 'const int ^_first^ ='],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MoveConstantsToTop.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      source('''
/// The space between two rows.
@Deprecated('Use the theme')
const double _gap = 8;

const int _first = 1, _second = 2;

$_settingsView
final class _Unused {}
'''),
    );
  }

  Future<void> test_fixMovesAfterTheConstantsAtTheTop() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: source('''
const double _gap = 8;

$_settingsView
const int _pageSize = 20;
'''),
      at: <String>['const int ^_pageSize^ ='],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MoveConstantsToTop.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      source('''
const double _gap = 8;

const int _pageSize = 20;

$_settingsView'''),
    );
  }

  Future<void> test_fixWithoutImports() async {
    // Arrange
    const code = '''
// Copyright (C) 2026 Fiber

enum SettingsTab { general }

const int _pageSize = 20;
''';
    await assertInFile(
      file: 'src/features/settings/settings_provider.dart',
      code: code,
      at: <String>['const int ^_pageSize^ ='],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MoveConstantsToTop.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], '''
// Copyright (C) 2026 Fiber

const int _pageSize = 20;

enum SettingsTab { general }
''');
  }

  Future<void> test_fixedCodeIsNotReportedAgain() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: source('''
$_settingsView
const double _gap = 8;

final class _Unused {}

const int _pageSize = 20;
'''),
      at: <String>['const double ^_gap^ =', 'const int ^_pageSize^ ='],
    );
    final files = await EditorFix(result)
        .apply(factory: MoveConstantsToTop.new, provider: resourceProvider);

    // Assert
    await assertInFile(file: _view, code: files[result.path]!);
  }
}
