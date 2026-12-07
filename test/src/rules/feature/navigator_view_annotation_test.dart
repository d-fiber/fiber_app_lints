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

import 'package:fiber_app_lints/src/rules/feature/navigator_view_annotation.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NavigatorViewAnnotationTest);
  });
}

@reflectiveTest
final class NavigatorViewAnnotationTest extends AppRuleTest {
  @override
  void setUp() {
    rule = NavigatorViewAnnotation();
    super.setUp();
  }

  Future<void> test_annotated() => assertInFile(
    file: 'settings/settings_view.dart',
    code:
        "import 'package:fiber_app/fiber_app.dart';\n${source('''
@NavigatorView(name: 'settings')
final class SettingsView extends StatelessWidget {
  const SettingsView();
}
''')}",
  );

  Future<void> test_annotatedThroughAPrefix() => assertInFile(
    file: 'settings/settings_view.dart',
    code:
        "import 'package:fiber_app/fiber_app.dart' as nav;\n${source('''
@nav.NavigatorView(name: 'settings')
final class SettingsView extends StatelessWidget {
  const SettingsView();
}
''')}",
  );

  Future<void> test_annotatedThroughATypedef() => assertInFile(
    file: 'settings/settings_view.dart',
    code:
        "import 'package:fiber_app/fiber_app.dart';\n${source('''
typedef Screen = NavigatorView;

@Screen(name: 'settings')
final class SettingsView extends StatelessWidget {
  const SettingsView();
}
''')}",
  );

  Future<void> test_anotherAnnotation() => assertInFile(
    file: 'settings/settings_view.dart',
    code: source('''
@immutable
final class SettingsView extends StatelessWidget {
  const SettingsView();
}

const Object immutable = Object();
'''),
    at: <String>['final class ^SettingsView'],
  );

  Future<void> test_notAnnotated() => assertInFile(
    file: 'settings/settings_view.dart',
    code: source('''
final class SettingsView extends StatelessWidget {
  const SettingsView();
}
'''),
    at: <String>['final class ^SettingsView'],
  );

  Future<void> test_aWidgetOutsideAView() => assertInFile(
    file: 'settings/widgets/sync_result_tile.dart',
    code: source('''
final class SyncResultTile extends StatelessWidget {
  const SyncResultTile();
}
'''),
  );

  Future<void> test_annotatedThroughAConstant() => assertInFile(
    file: 'settings/settings_view.dart',
    code:
        "import 'package:fiber_app/fiber_app.dart';\n${source('''
const NavigatorView route = NavigatorView(name: 'settings');

@route
final class SettingsView extends StatelessWidget {
  const SettingsView();
}
''')}",
  );
}
