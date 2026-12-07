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

import 'package:fiber_app_lints/src/rules/feature/one_class_per_view.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(OneClassPerViewTest);
  });
}

@reflectiveTest
final class OneClassPerViewTest extends AppRuleTest {
  @override
  void setUp() {
    rule = OneClassPerView();
    super.setUp();
  }

  Future<void> test_theViewAlone() => assertInFile(
    file: 'settings/settings_view.dart',
    code: source('''
final class SettingsView extends StatelessWidget {
  const SettingsView();
}
'''),
  );

  Future<void> test_aPrivateWidgetNextToTheView() => assertInFile(
    file: 'settings/settings_view.dart',
    code: source('''
final class SettingsView extends StatelessWidget {
  const SettingsView();
}

final class _SyncResultTile extends StatelessWidget {
  const _SyncResultTile();
}
'''),
    at: <String>['final class ^_SyncResultTile'],
  );

  Future<void> test_everyOtherDeclaration() => assertInFile(
    file: 'settings/settings_view.dart',
    code: source('''
final class SettingsView extends StatelessWidget {
  const SettingsView();
}

enum _Tab { general }

String _title(int index) => '\$index';

extension _Twice on int {
  int get twice => this * 2;
}
'''),
    at: <String>['enum ^_Tab', 'String ^_title', 'extension ^_Twice'],
  );

  Future<void> test_constantsNextToTheView() => assertInFile(
    file: 'settings/settings_view.dart',
    code: source('''
const int _gap = 8;
final List<String> _tabs = <String>['general'];
const String title = 'Settings', subtitle = 'All';

final class SettingsView extends StatelessWidget {
  const SettingsView();
}
'''),
  );

  Future<void> test_constantsInAPartOfTheView() {
    // Arrange
    newFile(
      '$testPackageLibPath/settings/settings_view.dart',
      source('''
part 'settings_tabs.dart';

final class SettingsView extends StatelessWidget {
  const SettingsView();
}
'''),
    );

    // Assert
    return assertInFile(
      file: 'settings/settings_tabs.dart',
      code: "part of 'settings_view.dart';\n\nconst int _first = 0;\n",
    );
  }

  Future<void> test_aPartOfTheView() {
    // Arrange
    newFile(
      '$testPackageLibPath/settings/settings_view.dart',
      source('''
part 'settings_tabs.dart';

final class SettingsView extends StatelessWidget {
  const SettingsView();
}
'''),
    );

    // Assert
    return assertInFile(
      file: 'settings/settings_tabs.dart',
      code: "part of 'settings_view.dart';\n\nenum _Tab { general }\n",
      at: <String>['enum ^_Tab'],
    );
  }

  Future<void> test_aGeneratedPartOfTheView() {
    // Arrange
    newFile(
      '$testPackageLibPath/settings/settings_view.dart',
      source('''
part 'settings_view.g.dart';

final class SettingsView extends StatelessWidget {
  const SettingsView();
}
'''),
    );

    // Assert
    return assertInFile(
      file: 'settings/settings_view.g.dart',
      code: "part of 'settings_view.dart';\n\nconst int _\$routes = 0;\n",
    );
  }

  Future<void> test_theViewAfterAnotherClass() => assertInFile(
    file: 'settings/settings_view.dart',
    code: source('''
final class _Tile extends StatelessWidget {
  const _Tile();
}

final class SettingsView extends StatelessWidget {
  const SettingsView();
}
'''),
    at: <String>['final class ^_Tile'],
  );

  Future<void> test_anotherFile() => assertInFile(
    file: 'settings/widgets/sync_result_tile.dart',
    code: source('''
final class SyncResultTile extends StatelessWidget {
  const SyncResultTile();
}

final class _Label extends StatelessWidget {
  const _Label();
}
'''),
  );

  Future<void> test_theCorrectionNamesTheFile() async {
    newFile(
      '$testPackageLibPath/settings/settings_view.dart',
      source('''
final class SettingsView extends StatelessWidget {
  const SettingsView();
}

final class _SyncResultTile extends StatelessWidget {
  const _SyncResultTile();
}
'''),
    );
    final resolved = await resolveFile(
      '$testPackageLibPath/settings/settings_view.dart',
    );
    final diagnostic = resolved.diagnostics.singleWhere(
      (diagnostic) => diagnostic.diagnosticCode.lowerCaseName == rule.name,
    );
    expect(
      diagnostic.correctionMessage,
      contains('widgets/sync_result_tile.dart'),
    );
  }
}
