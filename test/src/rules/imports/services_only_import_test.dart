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

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:fiber_app_lints/src/rules/imports/services_only_import.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ServicesOnlyImportTest);
  });
}

@reflectiveTest
final class ServicesOnlyImportTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = ServicesOnlyImport();
    newPackage('fiber_logan')
      ..addFile('lib/logan.dart', 'final class Logan {}\n')
      ..addFile('lib/write.dart', 'const int logan = 0;\n');
    newPackage('fiber_database')
        .addFile('lib/database.dart', 'final class Database {}\n');
    newPackage('fiber_preferences')
        .addFile('lib/preferences.dart', 'final class Preferences {}\n');
    newPackage('fiber_preferences_d')
        .addFile('lib/preferences_d.dart', 'final class PreferencesDao {}\n');
    newPackage('fiber_logan_d')
        .addFile('lib/logan_d.dart', 'final class LoganStorage {}\n');
    newPackage('fiber_jobs_d')
        .addFile('lib/jobs_d.dart', 'final class JobsDao {}\n');
    newPackage('fiber_analytika_d')
        .addFile('lib/analytika_d.dart', 'final class AnalytikaDaos {}\n');
    newPackage('fiber_analytika')
      ..addFile('lib/recording.dart', 'final class AnalytikaRecording {}\n')
      ..addFile('lib/analytika.dart', 'final class Analytika {}\n')
      ..addFile(
        'lib/testing.dart',
        'Future<void> startAnalytikaForTest() async {}\n',
      );
    newPackage('fiber_services')
        .addFile('lib/fiber_services.dart', 'final class FiberServices {}\n');
    newPackage('fiber_daemon')
        .addFile('lib/daemon.dart', 'final class Daemon {}\n');
    super.setUp();
  }

  Future<void> test_fullLibraryOfLogan() async {
    // Arrange
    const code = '''
import 'package:fiber_logan/logan.dart';

Logan? read;
''';

    // Assert
    await assertDiagnostics(code, [lint(7, 32)]);
  }

  Future<void> test_exportOfAServicesPackage() async {
    // Arrange
    const code = '''
export 'package:fiber_services/fiber_services.dart';
''';

    // Assert
    await assertDiagnostics(code, [
      lint(
        7,
        44,
        messageContainsAll: ['package:fiber_services/fiber_services.dart'],
      ),
    ]);
  }

  Future<void> test_writeLibraryOfLogan() async {
    // Arrange
    const code = '''
import 'package:fiber_logan/write.dart';

const int written = logan;
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_otherLibraries() async {
    // Arrange
    const code = '''
import 'dart:async';

Future<void>? pending;
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_databaseIsOfTheServices() async {
    // Arrange
    const code = '''
import 'package:fiber_database/database.dart';

Database? read;
''';

    // Assert
    await assertDiagnostics(code, [lint(7, 38)]);
  }

  Future<void> test_preferencesAreOfTheServices() async {
    // Arrange
    const code = '''
import 'package:fiber_preferences/preferences.dart';

Preferences? read;
''';

    // Assert
    await assertDiagnostics(code, [lint(7, 44)]);
  }

  Future<void> test_dataOfAnalytikaIsOfTheServices() async {
    // Arrange
    const code = '''
import 'package:fiber_analytika_d/analytika_d.dart';

AnalytikaDaos? daos;
''';

    // Assert
    await assertDiagnostics(code, [lint(7, 44)]);
  }

  Future<void> test_analytikaIsOfTheServices() async {
    // Arrange
    const code = '''
import 'package:fiber_analytika/recording.dart';

AnalytikaRecording? recording;
''';

    // Assert
    await assertDiagnostics(code, [lint(7, 40)]);
  }

  Future<void> test_mainLibraryOfAnalytikaIsOfTheServices() async {
    // Arrange
    const code = '''
import 'package:fiber_analytika/analytika.dart';

Analytika? analytika;
''';

    // Assert
    await assertDiagnostics(code, [
      lint(
        7,
        40,
        messageContainsAll: ['package:fiber_analytika/analytika.dart'],
      ),
    ]);
  }

  Future<void> test_testingOfAnalytikaIsOfTheServices() async {
    // Arrange
    const code = '''
import 'package:fiber_analytika/testing.dart';

Future<void> start() => startAnalytikaForTest();
''';

    // Assert
    await assertDiagnostics(code, [lint(7, 38)]);
  }

  Future<void> test_analytikaExportedIsReported() async {
    // Arrange
    const code = '''
export 'package:fiber_analytika/analytika.dart';
''';

    // Assert
    await assertDiagnostics(code, [lint(7, 40)]);
  }

  Future<void> test_dataOfThePreferencesIsOfTheServices() async {
    // Arrange
    const code = '''
import 'package:fiber_preferences_d/preferences_d.dart';

PreferencesDao? read;
''';

    // Assert
    await assertDiagnostics(code, [lint(7, 48)]);
  }

  Future<void> test_tablesOfLoganAreOfTheServices() async {
    // Arrange
    const code = '''
import 'package:fiber_logan_d/logan_d.dart';

LoganStorage? read;
''';

    // Assert
    await assertDiagnostics(code, [lint(7, 36)]);
  }

  Future<void> test_dataOfTheJobsIsOfTheServices() async {
    // Arrange
    const code = '''
import 'package:fiber_jobs_d/jobs_d.dart';

JobsDao? read;
''';

    // Assert
    await assertDiagnostics(code, [lint(7, 34)]);
  }

  Future<void> test_daemonIsReadByTheServicesOnly() async {
    // Arrange
    const code = '''
import 'package:fiber_daemon/daemon.dart';

Daemon? read;
''';

    // Assert
    await assertDiagnostics(code, [lint(7, 34)]);
  }

  Future<void> test_daemonExportedIsReported() async {
    // Arrange
    const code = '''
export 'package:fiber_daemon/daemon.dart';
''';

    // Assert
    await assertDiagnostics(code, [lint(7, 34)]);
  }

  Future<void> test_conditionalImport() async {
    // Arrange
    const code = '''
import 'dart:async' if (dart.library.io) 'package:fiber_logan/logan.dart';

Future<void>? pending;
''';

    // Assert
    await assertDiagnostics(code, [lint(41, 32)]);
  }
}
