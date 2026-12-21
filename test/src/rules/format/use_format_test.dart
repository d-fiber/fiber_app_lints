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

import 'package:fiber_app_lints/src/rules/format/use_format.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UseFormatTest);
    defineReflectiveTests(UseFormatOfFiberLog1Test);
  });
}

/// The members of the SDK the tested code reads, missing from the SDK of the
/// tests.
const String _sdk = '''
extension on DateTime {
  int get day => 1;
  int get month => 1;
}

extension on Duration {
  int get inMinutes => 0;
}

extension on double {
  String toStringAsFixed(int digits) => '';
}
''';

/// A group of log messages, its writer and a provider that writes it.
const String _syncLogs = r'''
@Log(tag: 'sync')
abstract final class SyncLogs {
  @InfoLog('Synced on {day}.')
  void done({required String day});
}

final class _SyncLogs implements SyncLogs {
  const _SyncLogs();

  @override
  void done({required String day}) {}
}

extension SyncLogsExtension on LogGroups {
  SyncLogs get sync => const _SyncLogs();
}

final class SyncProvider extends ProviderNotifier<int> {
  SyncProvider() : super(0);

  void synced(DateTime date) {
    log.sync.done(day: '${date.day}/${date.month}');
  }
}
''';

@reflectiveTest
final class UseFormatTest extends AppRuleTest {
  @override
  void setUp() {
    rule = UseFormat();
    super.setUp();
  }

  Future<void> test_amountOfAPrice() async {
    // Arrange
    const text = r"'${price.amount} €'";
    const code =
        '''
import 'package:fiber_app/fiber_app.dart';

String label(Money price) => $text;
''';

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf(text), text.length, correctionContains: 'Format.currency')]);
  }

  Future<void> test_price() async {
    // Arrange
    const text = r"'Total: $price'";
    const code =
        '''
import 'package:fiber_app/fiber_app.dart';

String label(Money price) => $text;
''';

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: text)]);
  }

  Future<void> test_fieldsOfADate() async {
    // Arrange
    const text = r"'${date.day}/${date.month}'";
    const code = '${_sdk}String label(DateTime date) => $text;\n';

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf(text), text.length, correctionContains: 'Format.date')]);
  }

  Future<void> test_inALog() async {
    // Arrange
    const logs = r'''
void synced(DateTime date, Duration duration) {
  log.info(message: 'Synced on ${date.day}/${date.month}.');
  log.info(message: 'Synced.', data: {'at': '${date.day}/${date.month}'});
  log.info(message: 'Took ${duration.inMinutes} min.');
}
''';
    const text = r"'${date.day}/${date.month}'";
    const code =
        "import 'package:fiber_log/write.dart';\n"
        '$_sdk${logs}String label(DateTime date) => $text;\n';

    // Assert
    await assertDiagnostics(code, [lint(code.lastIndexOf(text), text.length)]);
  }

  Future<void> test_inALogGroupMessage() async {
    // Arrange
    const text = r"'${date.day}/${date.month}'";
    const code =
        "import 'package:fiber_app/fiber_app.dart';\n"
        '$_sdk${_syncLogs}String label(DateTime date) => $text;\n';

    // Assert
    await assertDiagnostics(code, [lint(code.lastIndexOf(text), text.length)]);
  }

  Future<void> test_inAMethodOfAnotherAnnotatedClass() async {
    // Arrange
    const others = r'''
final class Messages {
  const Messages({required String tag});
}

@Messages(tag: 'sync')
abstract final class SyncTexts {
  String done({required String day});
}

String synced(SyncTexts texts, DateTime date) =>
    texts.done(day: '${date.day}');
''';
    const text = r"'${date.day}'";
    const code = '$_sdk$others';

    // Assert
    await assertDiagnostics(code, [lint(code.lastIndexOf(text), text.length)]);
  }

  Future<void> test_duration() async {
    // Arrange
    const text = r"'${duration.inMinutes} min'";
    const code = '${_sdk}String label(Duration duration) => $text;\n';

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf(text), text.length, correctionContains: 'Format.duration')]);
  }

  Future<void> test_textTheUserEdits() async {
    // Arrange
    const reported = r"'${duration.inMinutes} min'";
    const code =
        "import 'package:flutter/widgets.dart';\n"
        '${_sdk}TextEditingController controller(Duration duration) =>\n'
        "    TextEditingController(text: '\${duration.inMinutes}');\n"
        'Widget field(Duration duration) =>\n'
        "    TextFormField(initialValue: '\${duration.inMinutes}');\n"
        'void write(TextEditingController controller, Duration duration) {\n'
        "  controller.text = '\${duration.inMinutes}';\n"
        '}\n'
        'Text label(Duration duration) => Text($reported);\n';

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf(reported), reported.length)]);
  }

  Future<void> test_toStringAsFixed() async {
    // Arrange
    const call = 'ratio.toStringAsFixed(2)';
    const code = '${_sdk}String label(double ratio) => $call;\n';

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf(call), call.length, correctionContains: 'Format.number')]);
  }

  Future<void> test_toStringAsFixedInAString() async {
    // Arrange
    const text = r"'${ratio.toStringAsFixed(1)} %'";
    const code = '${_sdk}String label(double ratio) => $text;\n';

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: text)]);
  }

  Future<void> test_otherValues() async {
    // Arrange
    const code = r'''
String label({required String name, required int count}) =>
    '$name ($count)';
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_paddedFieldOfADate() async {
    // Arrange
    const text = r"'${date.day.toString().padLeft(2, '0')}/'";
    const code =
        '''
${_sdk}extension on String {
  String padLeft(int width, [String padding = ' ']) => this;
}

String label(DateTime date) => $text;
''';

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf(text), text.length, correctionContains: 'Format.date')]);
  }

  Future<void> test_toStringOfAValue() async {
    // Arrange
    const date = 'date.toString()';
    const amount = 'price.amount.toString()';
    const code =
        '''
import 'package:fiber_app/fiber_app.dart';
$_sdk
String day(DateTime date) => $date;
String amount(Money price) => $amount;
String count(int count) => count.toString();
''';

    // Assert
    await assertDiagnostics(code, [
      lint(code.indexOf(date), date.length, correctionContains: 'Format.date'),
      lint(code.indexOf(amount), amount.length, correctionContains: 'Format.currency'),
    ]);
  }

  Future<void> test_toStringAsPrecision() async {
    // Arrange
    const call = 'ratio.toStringAsPrecision(3)';
    const code =
        '''
${_sdk}extension on num {
  String toStringAsPrecision(int digits) => '';
}

String label(double ratio) => $call;
''';

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf(call), call.length, correctionContains: 'Format.number')]);
  }

  Future<void> test_nullableAndAliasedDates() async {
    // Arrange
    const nullable = r"'${date?.day}'";
    const aliased = r"'${when.month}'";
    const code =
        '''
${_sdk}typedef When = DateTime;

String day(DateTime? date) => $nullable;
String month(When when) => $aliased;
''';

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: nullable), at(code: code, literal: aliased)]);
  }

  Future<void> test_testFile() async {
    // Arrange
    final file = newFile(
      '$testPackageRootPath/test/label_test.dart',
      '${_sdk}String label(DateTime date) => \'\${date.day}\';\n',
    );

    // Assert
    await assertNoDiagnosticsInFile(file.path);
  }
}

/// The group of fiber_log 1, annotated with `@LogMessages`.
@reflectiveTest
final class UseFormatOfFiberLog1Test extends AppRuleTest {
  @override
  bool get isLegacyLog => true;

  @override
  void setUp() {
    rule = UseFormat();
    super.setUp();
  }

  Future<void> test_inALogGroupMessage() async {
    // Arrange
    const text = r"'${date.day}/${date.month}'";
    final code =
        "import 'package:fiber_app/fiber_app.dart';\n"
        '$_sdk${_syncLogs.replaceFirst('@Log(', '@LogMessages(')}String label(DateTime date) => $text;\n';

    // Assert
    await assertDiagnostics(code, [lint(code.lastIndexOf(text), text.length)]);
  }
}
