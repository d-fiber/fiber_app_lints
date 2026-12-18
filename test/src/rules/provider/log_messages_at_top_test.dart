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
import 'package:fiber_app_lints/src/fixes/provider/move_log_messages_to_top.dart';
import 'package:fiber_app_lints/src/rules/provider/log_messages_at_top.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(LogMessagesAtTopTest);
    defineReflectiveTests(LogMessagesAtTopOfFiberLog1Test);
  });
}

/// The file of the provider of the tests.
const String _file = 'src/features/settings/settings_provider.dart';

/// The import of the tests.
const String _import = "import 'package:fiber_app/fiber_app.dart';\n";

/// A group of log messages.
const String _logs = '''
@Log(tag: 'settings')
abstract final class SettingsLogs {
  @InfoLog('Sync asked.')
  void syncAsked();
}
''';

/// The state of the provider.
const String _state = '''
final class SettingsState {
  bool isSyncing = false;
}
''';

/// The provider.
const String _provider = '''
final class SettingsProvider extends ProviderNotifier<SettingsState> {
  SettingsProvider() : super(SettingsState());
}
''';

@reflectiveTest
final class LogMessagesAtTopTest extends AppRuleTest {
  @override
  void setUp() {
    rule = AppOnlyRule(LogMessagesAtTop());
    super.setUp();
  }

  Future<void> test_aboveTheState() => assertInFile(file: _file, code: '$_import\n$_logs\n$_state\n$_provider');

  Future<void> test_belowATypeItUses() => assertInFile(
    file: _file,
    code:
        '$_import\nenum SyncSkipReason { offline }\n\n$_logs\n$_state\n'
        '$_provider',
  );

  Future<void> test_belowTheState() async {
    // Act
    await assertInFile(
      file: _file,
      code: '$_import\n$_state\n$_logs\n$_provider',
      at: <String>['abstract final class ^SettingsLogs^'],
    );

    // Assert
    final diagnostic = result.diagnostics.single;
    expect(diagnostic.message, "'SettingsLogs' is declared below 'SettingsState'.");
    expect(
      diagnostic.correctionMessage,
      'Declare one group of log messages per provider, above its state: '
      "move 'SettingsLogs' above 'SettingsState'.",
    );
  }

  Future<void> test_belowTheProvider() async {
    // Act
    await assertInFile(
      file: _file,
      code: '$_import\n$_state\n$_provider\n$_logs',
      at: <String>['abstract final class ^SettingsLogs^'],
    );

    // Assert
    expect(result.diagnostics.single.message, "'SettingsLogs' is declared below 'SettingsState'.");
  }

  Future<void> test_belowAProviderWithoutItsState() async {
    // Act
    await assertInFile(
      file: _file,
      code:
          '$_import\n'
          'final class SettingsProvider extends ProviderNotifier<Duration> {\n'
          '  SettingsProvider() : super(Duration.zero);\n'
          '}\n\n'
          '$_logs',
      at: <String>['abstract final class ^SettingsLogs^'],
    );

    // Assert
    expect(result.diagnostics.single.message, "'SettingsLogs' is declared below 'SettingsProvider'.");
  }

  Future<void> test_aSecondGroup() async {
    // Act
    await assertInFile(
      file: _file,
      code:
          '$_import\n$_logs\n'
          "@Log(tag: 'sync')\n"
          'abstract final class SyncLogs {\n'
          "  @InfoLog('Sync done.')\n"
          '  void done();\n'
          '}\n\n'
          '$_state\n$_provider',
      at: <String>['abstract final class ^SyncLogs^'],
    );

    // Assert
    expect(
      result.diagnostics.single.correctionMessage,
      endsWith("move the messages of 'SyncLogs' into 'SettingsLogs'."),
    );
  }

  Future<void> test_aFileWithoutProvider() =>
      assertInFile(file: 'src/features/settings/settings_view.dart', code: '$_import\n$_state\n$_logs');

  Future<void> test_aGeneratedFile() => assertInFile(
    file: 'src/features/settings/settings_provider.g.dart',
    code: '$_import\n$_state\n$_logs\n$_provider',
  );

  Future<void> test_aPackageWithoutFiberApp() {
    // Arrange
    dependOnFiberApp(false);

    // Assert
    return assertInFile(file: _file, code: '$_import\n$_state\n$_logs\n$_provider');
  }

  Future<void> test_fixMovesAboveTheState() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: '$_import\n$_state\n$_provider\n/// The logs of the settings.\n$_logs',
      at: <String>['abstract final class ^SettingsLogs^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveLogMessagesToTop.new, provider: resourceProvider);

    // Assert
    expect(files[result.path], '$_import\n/// The logs of the settings.\n$_logs\n$_state\n$_provider');
  }

  Future<void> test_fixLeavesASecondGroup() async {
    // Arrange
    await assertInFile(
      file: _file,
      code:
          '$_import\n$_logs\n'
          "@Log(tag: 'sync')\n"
          'abstract final class SyncLogs {}\n\n'
          '$_state\n$_provider',
      at: <String>['abstract final class ^SyncLogs^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveLogMessagesToTop.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixedCodeIsNotReportedAgain() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: '$_import\n$_state\n$_logs\n$_provider',
      at: <String>['abstract final class ^SettingsLogs^'],
    );
    final files = await EditorFix(result).apply(factory: MoveLogMessagesToTop.new, provider: resourceProvider);

    // Assert
    await assertInFile(file: _file, code: files[result.path]!);
  }
}

/// The group of fiber_log 1, annotated with `@LogMessages`.
@reflectiveTest
final class LogMessagesAtTopOfFiberLog1Test extends AppRuleTest {
  @override
  bool get isLegacyLog => true;

  @override
  void setUp() {
    rule = AppOnlyRule(LogMessagesAtTop());
    super.setUp();
  }

  Future<void> test_aboveTheState() =>
      assertInFile(file: _file, code: '$_import\n${_logs.replaceFirst('@Log(', '@LogMessages(')}\n$_state\n$_provider');

  Future<void> test_belowTheState() async {
    // Act
    await assertInFile(
      file: _file,
      code: '$_import\n$_state\n${_logs.replaceFirst('@Log(', '@LogMessages(')}\n$_provider',
      at: <String>['abstract final class ^SettingsLogs^'],
    );

    // Assert
    expect(result.diagnostics.single.message, "'SettingsLogs' is declared below 'SettingsState'.");
  }
}
