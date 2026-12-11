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

import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/utilities.dart' show parseString;
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_testing/src/analysis_rule/pub_package_resolution.dart' show ExpectedDiagnostic;
import 'package:fiber_app_lints/src/fixes/style/remove_comment.dart';
import 'package:fiber_app_lints/src/rules/style/no_comment_in_app.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoCommentInAppTest);
  });
}

@reflectiveTest
final class NoCommentInAppTest extends AppRuleTest {
  static const String _header = '''
// Copyright (C) 2026 Fiber
//
// All rights reserved.
''';

  @override
  void setUp() {
    rule = NoCommentInApp();
    super.setUp();
  }

  Future<void> test_headerOnly() =>
      assertInFile(file: 'tasks/tasks_provider.dart', code: '${_header}\nint count = 0;\n');

  Future<void> test_comments() {
    const code =
        '''
$_header
/// The count.
/// Starts at zero.
int count = 0; // the count

/* old */
int total = 0;
''';
    return assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: code,
      at: <String>['^/// The count.\n/// Starts at zero.^\n', '; ^// the count^', '^/* old */^'],
    );
  }

  Future<void> test_instructionsStay() async {
    // Act
    final reported = await _reportedIn('''
$_header
// ignore_for_file: unused_element
// @dart=3.9
// dart format off
int count = 0; // ignore: unused_field
// coverage:ignore-line
// TODO: read the count from the services
//   once they give it.
/* FIXME(team) */ int total = 0;
// HACK: until the next version.
// UNDONE
''');

    // Assert
    expect(reported, isEmpty);
  }

  Future<void> test_commentsAroundAnInstruction() async {
    // Act
    final reported = await _reportedIn('''
$_header
// Before.
// ignore: unused_element
// After.
// TODO: later
// Not indented, so not part of the TODO.
// ignored by nobody
// todo in small letters
''');

    // Assert
    expect(reported, <String>[
      '// Before.',
      '// After.',
      '// Not indented, so not part of the TODO.\n'
          '// ignored by nobody\n'
          '// todo in small letters',
    ]);
  }

  /// The text of each comment that the rule reports in [code].
  Future<List<String>> _reportedIn(String code) async {
    final file = newFile('$testPackageLibPath/tasks/tasks_view.dart', code);
    final unit = await resolveFile(file.path);
    return <String>[
      for (final diagnostic in unit.diagnostics)
        if (diagnostic.diagnosticCode.lowerCaseName == 'no_comment_in_app')
          code.substring(diagnostic.offset, diagnostic.offset + diagnostic.length),
    ];
  }

  Future<void> test_withoutHeader() {
    const code = '''
// A note.
int count = 0;
''';
    return assertInFile(file: 'tasks/widgets/task_tile.dart', code: code, at: <String>['^// A note.^']);
  }

  Future<void> test_generatedFile() =>
      assertInFile(file: 'gen/app/strings.g.dart', code: '// Generated.\nint count = 0;\n');

  Future<void> test_headerWithWindowsLineEnds() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code: '${_header.replaceAll('\n', '\r\n')}\r\nint count = 0;\r\n',
  );

  Future<void> test_headerAfterAByteOrderMark() =>
      assertInFile(file: 'tasks/tasks_provider.dart', code: '﻿$_header\nint count = 0;\n');

  Future<void> test_generatedNotice() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code:
        '// GENERATED CODE - DO NOT MODIFY BY HAND\n'
        '// Generated by fiber forge from shop.forge: run\n'
        '// fiber forge\n'
        '// to change the theme; a change made here by hand is overwritten.\n'
        '\n'
        'int count = 0;\n',
  );

  Future<void> test_generatedNoticeThenAComment() {
    const code = '''
// GENERATED CODE - DO NOT MODIFY BY HAND
// Generated by fiber forge.

// A note.
int count = 0;
''';
    return assertInFile(file: 'tasks/tasks_provider.dart', code: code, at: <String>['^// A note.^']);
  }

  Future<void> test_headerThenAComment() {
    const code =
        '''
$_header
// A note.
int count = 0;
''';
    return assertInFile(file: 'tasks/tasks_provider.dart', code: code, at: <String>['^// A note.^']);
  }

  Future<void> test_commentLikeTextInStrings() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code: """
const String url = 'https://fiber.dev';
const String block = '/* not a comment */';
const String lines = '''
// not a comment
/// nor this one
''';
""",
  );

  Future<void> test_commentInsideAnInterpolation() {
    const code = r'''
int count = 0;
String text = '${count /* count */}';
''';
    return assertInFile(file: 'tasks/tasks_provider.dart', code: code, at: <String>['^/* count */^']);
  }

  Future<void> test_testFile() async {
    final file = newFile('$testPackageRootPath/test/tasks_test.dart', '// A note.\nvoid main() {}\n');
    await assertDiagnosticsInFile(file.path, <ExpectedDiagnostic>[lint(0, '// A note.'.length)]);
  }

  Future<void> test_fixRemovesEveryComment() => _assertFixed(
    code: r'''
// Copyright (C) 2026 Fiber
//
// All rights reserved.

/// The count.
/// Starts at zero.
int count = 0; // the count
// the next one
int total = 0;

/* old */ int other = 0;

int sum(int a, int b) {
  // Adds.

  return a /* left */ + b;
}

int call() => sum(/* first */ 1, 2);

String text = '${count /* count */}';
''',
    fixed: r'''
// Copyright (C) 2026 Fiber
//
// All rights reserved.

int count = 0;
int total = 0;

int other = 0;

int sum(int a, int b) {

  return a + b;
}

int call() => sum(1, 2);

String text = '${count}';
''',
  );

  Future<void> test_fixWithWindowsLineEnds() => _assertFixed(
    code: 'int count = 0; // the count\r\n// alone\r\nint total = 0;\r\n',
    fixed: 'int count = 0;\r\nint total = 0;\r\n',
  );

  Future<void> test_fixAtTheEndOfTheFile() => _assertFixed(code: 'int count = 0;\n// last', fixed: 'int count = 0;\n');

  Future<void> test_emptyFile() => assertInFile(file: 'tasks/tasks_provider.dart', code: '');

  Future<void> test_fixOfAFileWithOnlyAComment() => _assertFixed(code: '/// Nothing yet.\n', fixed: '');

  Future<void> _assertFixed({required String code, required String fixed}) async {
    final path = newFile('$testPackageLibPath/tasks/tasks_provider.dart', code).path;
    final unit = await resolveFile(path);
    final library = await unit.session.getResolvedLibraryContaining(path);
    final edits = <SourceEdit>[];
    for (final diagnostic in unit.diagnostics.where((diagnostic) => diagnostic.diagnosticCode == NoCommentInApp.code)) {
      final producer = RemoveComment(
        context: CorrectionProducerContext.createResolved(
          libraryResult: library as ResolvedLibraryResult,
          unitResult: unit,
          applyingBulkFixes: true,
          selectionOffset: diagnostic.offset,
          selectionLength: diagnostic.length,
        ),
      );
      final builder = ChangeBuilder(session: unit.session);
      await producer.compute(builder);
      for (final fileEdit in builder.sourceChange.edits) {
        edits.addAll(fileEdit.edits);
      }
    }
    edits.sort((a, b) => b.offset.compareTo(a.offset));
    final result = SourceEdit.applySequence(code, edits);
    expect(result, fixed);
    parseString(content: result);
    newFile(path, result);
    await assertDiagnosticsInFile(path, const <ExpectedDiagnostic>[]);
  }

  Future<void> test_workLeftToDoInDocAndBlockComments() async {
    // Act
    final reported = await _reportedIn('''
/// TODO: read the total from the services.
int a = 0;

/** FIXME: round the total. */
int b = 0;

/*
 * HACK: the services give cents.
 */
int c = 0;

/* A note. */
int d = 0;
''');

    // Assert
    expect(reported, <String>['/* A note. */']);
  }
}
