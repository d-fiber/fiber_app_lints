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

import 'package:fiber_app_lints/src/rules/architecture/jobs_write_in_app.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(JobsWriteInAppTest);
  });
}

/// `Jobs` of fiber_services, reduced to the members the tests call.
const String _jobs = '''
final class JobId {
  const JobId();
}

final class JobGroup {
  const JobGroup();
}

abstract final class Jobs {
  static Future<JobId> enqueue({required Object task}) async => const JobId();

  static Future<bool> cancel(JobId id) async => true;

  static Future<void> retry(JobId id) async {}

  static void pause() {}

  static void resume() {}

  static JobGroup get pending => const JobGroup();

  static Object? byId(JobId id) => null;
}
''';

@reflectiveTest
final class JobsWriteInAppTest extends AppRuleTest {
  @override
  void setUp() {
    newPackage('fiber_services')
      ..addFile('lib/src/jobs/jobs.dart', _jobs)
      ..addFile('lib/fiber_services.dart', "export 'src/jobs/jobs.dart';\n");
    rule = JobsWriteInApp();
    super.setUp();
  }

  Future<void> test_writes() async {
    // Arrange
    const code = '''
import 'package:fiber_services/fiber_services.dart';

final class UploadsProvider {
  Future<void> retry(JobId id) => Jobs.retry(id);

  Future<bool> cancel(JobId id) => Jobs.cancel(id);

  void pause() => Jobs.pause();

  void resume() => Jobs.resume();

  Future<JobId> add() => Jobs.enqueue(task: 1);
}
''';

    // Assert
    await assertDiagnostics(code, [
      lint(code.indexOf('retry(id)'), 'retry'.length),
      lint(code.indexOf('cancel(id)'), 'cancel'.length),
      lint(code.indexOf('Jobs.pause') + 'Jobs.'.length, 'pause'.length),
      lint(code.indexOf('Jobs.resume') + 'Jobs.'.length, 'resume'.length),
      lint(code.indexOf('enqueue('), 'enqueue'.length),
    ]);
  }

  Future<void> test_writeThroughAPrefix() async {
    // Arrange
    const code = '''
import 'package:fiber_services/fiber_services.dart' as services;

Future<void> retry(services.JobId id) => services.Jobs.retry(id);
''';

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf('retry(id)'), 'retry'.length)]);
  }

  Future<void> test_reads() async {
    // Arrange
    const code = '''
import 'package:fiber_services/fiber_services.dart';

final class UploadsProvider {
  JobGroup get pending => Jobs.pending;

  Object? upload(JobId id) => Jobs.byId(id);
}
''';

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_anotherClassNamedJobs() async {
    // Arrange
    const code = '''
abstract final class Jobs {
  static void retry(int id) {}
}

void retry() => Jobs.retry(1);
''';

    // Assert
    await assertNoDiagnostics(code);
  }
}
