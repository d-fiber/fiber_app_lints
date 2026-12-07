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

import 'package:fiber_app_lints/src/fixes/feature/make_constant_private.dart';
import 'package:fiber_app_lints/src/rules/feature/public_constant_used_locally.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PublicConstantUsedLocallyTest);
  });
}

/// The file of a view.
const String _view = 'src/features/settings/settings_view.dart';

@reflectiveTest
final class PublicConstantUsedLocallyTest extends AppRuleTest {
  @override
  void setUp() {
    rule = PublicConstantUsedLocally();
    super.setUp();
  }

  /// A view that reads [read], after [constants].
  String view({required String constants, String read = 'title'}) => source('''
$constants
final class SettingsView extends StatelessWidget {
  const SettingsView();

  String get label => $read;
}
''');

  Future<void> test_usedInItsFileOnly() => assertInFile(
    file: _view,
    code: view(constants: "const String title = 'Settings';\n"),
    at: <String>['const String ^title^ ='],
  );

  Future<void> test_alreadyPrivate() => assertInFile(
    file: _view,
    code: view(
      constants: "const String _title = 'Settings';\n",
      read: '_title',
    ),
  );

  Future<void> test_unusedIsLeftToUnusedConstant() => assertInFile(
    file: _view,
    code: view(constants: "const String title = 'Settings';\n", read: "''"),
  );

  Future<void> test_usedInAnotherFile() {
    newFile(
      '$testPackageLibPath/src/features/tasks/tasks_view.dart',
      "import '../settings/settings_view.dart';\n\n"
          'final String other = title;\n',
    );
    return assertInFile(
      file: _view,
      code: view(constants: "const String title = 'Settings';\n"),
    );
  }

  Future<void> test_exported() {
    newFile(
      '$testPackageLibPath/src/features/screens.dart',
      "export 'package:test/$_view';\n",
    );
    return assertInFile(
      file: _view,
      code: view(constants: "const String title = 'Settings';\n"),
    );
  }

  Future<void> test_usedElsewhereOnlyInTests() {
    newFile(
      '$testPackageRootPath/test/settings_view_test.dart',
      "import 'package:test/$_view';\n\nfinal String other = title;\n",
    );
    return assertInFile(
      file: _view,
      code: view(constants: "const String title = 'Settings';\n"),
      at: <String>['const String ^title^ ='],
    );
  }

  Future<void> test_aProvider() => assertInFile(
    file: 'src/features/settings/settings_provider.dart',
    code: 'final int pageSize = 20;\n\nint get pages => pageSize;\n',
    at: <String>['final int ^pageSize^ ='],
  );

  Future<void> test_aWidgetIsLeftToOneWidgetPerFile() => assertInFile(
    file: 'src/features/settings/widgets/sync_tile.dart',
    code: 'const double gap = 8;\n\ndouble get space => gap;\n',
  );

  Future<void> test_outsideTheScreens() => assertInFile(
    file: 'src/common/spacing.dart',
    code: 'const double gap = 8;\n\ndouble get space => gap;\n',
  );

  Future<void> test_fixRenamesTheConstantAndItsUses() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: view(
        constants: "const String title = 'Settings';\n",
        read: r"'$title ${title.length}'",
      ),
      at: <String>['const String ^title^ ='],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MakeConstantPrivate.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      view(
        constants: "const String _title = 'Settings';\n",
        read: r"'$_title ${_title.length}'",
      ),
    );
  }

  Future<void> test_fixRenamesInTheParts() async {
    // Arrange
    final part = newFile(
      '$testPackageLibPath/src/features/settings/settings_tabs.dart',
      "part of 'settings_view.dart';\n\nint get tabs => count;\n",
    );
    await assertInFile(
      file: _view,
      code: source('''
part 'settings_tabs.dart';

const int count = 2;

final class SettingsView extends StatelessWidget {
  const SettingsView();
}
'''),
      at: <String>['const int ^count^ ='],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MakeConstantPrivate.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], contains('const int _count = 2;'));
    expect(
      files[part.path],
      "part of 'settings_view.dart';\n\nint get tabs => _count;\n",
    );
  }

  Future<void> test_noFixWhenThePrivateNameIsTaken() async {
    // Arrange
    await assertInFile(
      file: _view,
      code: view(
        constants:
            "const String title = 'Settings';\n"
            "const String _title = 'Other';\n",
        read: r"'$title $_title'",
      ),
      at: <String>['const String ^title^ ='],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MakeConstantPrivate.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }
}
