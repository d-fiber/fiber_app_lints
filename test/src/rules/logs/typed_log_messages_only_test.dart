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

import 'package:fiber_app_lints/src/analysis/project/app_only_rule.dart';
import 'package:fiber_app_lints/src/fixes/logs/declare_typed_log_message.dart';
import 'package:fiber_app_lints/src/rules/logs/typed_log_messages_only.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(TypedLogMessagesOnlyTest);
    defineReflectiveTests(TypedLogMessagesOnlyOfFiberLog1Test);
  });
}

/// The file of the provider of the tests.
const String _file = 'src/features/settings/settings_provider.dart';

/// The import of the tests.
const String _import = "import 'package:fiber_app/fiber_app.dart';\n";

/// The state of the provider.
const String _state = '''
final class SettingsState {
  int sent = 0;
}
''';

@reflectiveTest
final class TypedLogMessagesOnlyTest extends AppRuleTest {
  @override
  void setUp() {
    rule = AppOnlyRule(TypedLogMessagesOnly());
    super.setUp();
  }

  Future<void> test_typedMessage() => assertInFile(
    file: _file,
    code:
        '$_import\n'
        "@Log(tag: 'settings')\n"
        'abstract final class SettingsLogs {\n'
        "  @InfoLog('Sync asked.')\n"
        '  void syncAsked();\n'
        '}\n\n'
        '$_state\n'
        'final class SettingsProvider extends ProviderNotifier<SettingsState> {\n'
        '  SettingsProvider() : super(SettingsState());\n'
        '}\n',
  );

  Future<void> test_rawLogInAView() async {
    // Act
    await assertInFile(
      file: 'src/features/settings/settings_view.dart',
      code: "${_import}void show() => Logan.info(message: 'Shown.');\n",
      at: <String>["=> ^Logan.info(message: 'Shown.')^"],
    );

    // Assert
    expect(
      result.diagnostics.single.message,
      "'Logan.info' writes a free text: an app writes only the typed messages of the @Log group of a provider.",
    );
  }

  Future<void> test_generatedFileIsNotRead() =>
      assertInFile(file: 'gen/log/settings.g.dart', code: "${_import}void show() => Logan.info(message: 'Shown.');\n");

  Future<void> test_fixDeclaresTheMessageInTheProvider() async {
    // Arrange
    await assertInFile(
      file: _file,
      code:
          '$_import\n'
          '$_state\n'
          'final class SettingsProvider extends ProviderNotifier<SettingsState> {\n'
          '  SettingsProvider() : super(SettingsState());\n'
          '\n'
          '  void sync(int count) {\n'
          r"    Logan.info(message: 'Sent $count tasks.');"
          '\n'
          '  }\n'
          '}\n',
      at: <String>[r"^Logan.info(message: 'Sent $count tasks.')^"],
    );

    // Act
    final files = await EditorFix(result).apply(factory: DeclareTypedLogMessage.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      '$_import\n'
      "part '../../../gen/log/settings/settings_provider.g.dart';\n"
      '\n'
      "@Log(tag: 'settings')\n"
      'abstract final class SettingsLogs {\n'
      "  @InfoLog('Sent {count} tasks.')\n"
      '  void sent({required int count});\n'
      '}\n'
      '\n'
      '$_state\n'
      'final class SettingsProvider extends ProviderNotifier<SettingsState> {\n'
      '  SettingsProvider() : super(SettingsState());\n'
      '\n'
      '  void sync(int count) {\n'
      '    log.settings.sent(count: count);\n'
      '  }\n'
      '}\n',
    );
  }

  Future<void> test_fixAddsTheMessageToTheGroupOfTheFile() async {
    // Arrange
    await assertInFile(
      file: _file,
      code:
          '$_import\n'
          "@Log(tag: 'settings')\n"
          'abstract final class SettingsLogs {\n'
          "  @InfoLog('Sync asked.')\n"
          '  void syncAsked();\n'
          '}\n\n'
          '$_state\n'
          'final class SettingsProvider extends ProviderNotifier<SettingsState> {\n'
          '  SettingsProvider() : super(SettingsState());\n'
          '\n'
          '  void sync(int count) {\n'
          r"    Logan.info(message: 'Sent $count tasks.');"
          '\n'
          '  }\n'
          '}\n',
      at: <String>[r"^Logan.info(message: 'Sent $count tasks.')^"],
    );

    // Act
    final files = await EditorFix(result).apply(factory: DeclareTypedLogMessage.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      '$_import\n'
      "@Log(tag: 'settings')\n"
      'abstract final class SettingsLogs {\n'
      "  @InfoLog('Sync asked.')\n"
      '  void syncAsked();\n'
      '\n'
      "  @InfoLog('Sent {count} tasks.')\n"
      '  void sent({required int count});\n'
      '}\n\n'
      '$_state\n'
      'final class SettingsProvider extends ProviderNotifier<SettingsState> {\n'
      '  SettingsProvider() : super(SettingsState());\n'
      '\n'
      '  void sync(int count) {\n'
      '    log.settings.sent(count: count);\n'
      '  }\n'
      '}\n',
    );
  }

  Future<void> test_noFixOutsideAProvider() async {
    // Arrange
    await assertInFile(
      file: 'src/features/settings/settings_view.dart',
      code: "${_import}void show() => Logan.info(message: 'Shown.');\n",
      at: <String>["=> ^Logan.info(message: 'Shown.')^"],
    );

    // Act
    final files = await EditorFix(result).apply(factory: DeclareTypedLogMessage.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }
}

/// The logger `Log` and the group `@LogMessages` of fiber_log 1, in a
/// project that has not moved to fiber_log 2.
@reflectiveTest
final class TypedLogMessagesOnlyOfFiberLog1Test extends AppRuleTest {
  @override
  bool get isLegacyLog => true;

  @override
  void setUp() {
    rule = AppOnlyRule(TypedLogMessagesOnly());
    super.setUp();
  }

  Future<void> test_typedMessage() => assertInFile(
    file: _file,
    code:
        '$_import\n'
        "@LogMessages(tag: 'settings')\n"
        'abstract final class SettingsLogs {\n'
        "  @InfoLog('Sync asked.')\n"
        '  void syncAsked();\n'
        '}\n\n'
        '$_state\n'
        'final class SettingsProvider extends ProviderNotifier<SettingsState> {\n'
        '  SettingsProvider() : super(SettingsState());\n'
        '}\n',
  );

  Future<void> test_rawLogInAView() async {
    // Act
    await assertInFile(
      file: 'src/features/settings/settings_view.dart',
      code: "${_import}void show() => Log.info(message: 'Shown.');\n",
      at: <String>["=> ^Log.info(message: 'Shown.')^"],
    );

    // Assert
    expect(result.diagnostics.single.message, startsWith("'Log.info' writes a free text"));
  }

  Future<void> test_fixDeclaresTheGroupOfFiberLog1() async {
    // Arrange
    await assertInFile(
      file: _file,
      code:
          '$_import\n'
          '$_state\n'
          'final class SettingsProvider extends ProviderNotifier<SettingsState> {\n'
          '  SettingsProvider() : super(SettingsState());\n'
          '\n'
          '  void sync(int count) {\n'
          r"    Log.info(message: 'Sent $count tasks.');"
          '\n'
          '  }\n'
          '}\n',
      at: <String>[r"^Log.info(message: 'Sent $count tasks.')^"],
    );

    // Act
    final files = await EditorFix(result).apply(factory: DeclareTypedLogMessage.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      '$_import\n'
      "part '../../../gen/log/settings/settings_provider.g.dart';\n"
      '\n'
      "@LogMessages(tag: 'settings')\n"
      'abstract final class SettingsLogs {\n'
      "  @InfoLog('Sent {count} tasks.')\n"
      '  void sent({required int count});\n'
      '}\n'
      '\n'
      '$_state\n'
      'final class SettingsProvider extends ProviderNotifier<SettingsState> {\n'
      '  SettingsProvider() : super(SettingsState());\n'
      '\n'
      '  void sync(int count) {\n'
      '    log.settings.sent(count: count);\n'
      '  }\n'
      '}\n',
    );
  }
}
