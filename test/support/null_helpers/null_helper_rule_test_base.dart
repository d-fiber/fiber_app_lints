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
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:fiber_app_lints/src/fixes/null_helpers/write_null_helper.dart';
import 'package:test/test.dart';

/// The helpers of fiber_app for values that may be `null`, as fiber_app
/// declares them.
const String _helpers = '''
extension on String {
  String trim() => this;
}

extension NullableStringExtension on String? {
  String get orEmpty => this ?? '';
  bool get isNullOrEmpty => this == null || this!.isEmpty;
  bool get isNotNullOrEmpty => !isNullOrEmpty;
  bool get isNullOrBlank => this == null || this!.trim().isEmpty;
  bool get isNotNullOrBlank => !isNullOrBlank;
  String orIfBlank(String fallback) => isNullOrBlank ? fallback : this!;
  String? get nullIfBlank => isNullOrBlank ? null : this;
}

extension StringBlankExtension on String {
  bool get isBlank => trim().isEmpty;
  bool get isNotBlank => trim().isNotEmpty;
}

extension NullableListExtension<T> on List<T>? {
  List<T> get orEmpty => this ?? const [];
  bool get isNullOrEmpty => this == null || this!.isEmpty;
  bool get isNotNullOrEmpty => !isNullOrEmpty;
}

extension NullableIntExtension on int? {
  int get orZero => this ?? 0;
}

extension NullableDoubleExtension on double? {
  double get orZero => this ?? 0.0;
}
''';

/// A test of a rule of the helpers for values that may be `null`, in a
/// package that sees `package:fiber_app/fiber_app.dart`, which exports the
/// helpers.
abstract base class NullHelperRuleTest extends AnalysisRuleTest {
  @override
  void setUp() {
    newPackage('fiber_app')
      ..addFile('lib/src/values/extensions/helpers.dart', _helpers)
      ..addFile('lib/fiber_app.dart', "export 'src/values/extensions/helpers.dart';\n");
    newPackage('other').addFile('lib/other.dart', _helpers);
    super.setUp();
  }

  /// [body] after the import of fiber_app, with a `Task` to read, and the
  /// `trim` of the SDK, missing from the SDK of the tests.
  String source(String body) => '''
import 'package:fiber_app/fiber_app.dart';

class Task {
  Task(this.title, {this.note, this.tags, this.count, this.ratio});
  final String title;
  final String? note;
  final List<String>? tags;
  final int? count;
  final double? ratio;
}

String fallbackOf(String? text) => text.orIfBlank('-');

extension on String {
  String trim() => this;
}

$body''';

  /// Expects one diagnostic, on [snippet] of [code].
  Future<void> expectOne({required String code, required String snippet}) =>
      assertDiagnostics(code, [lint(code.indexOf(snippet), snippet.length)]);

  /// The code after the quick fix of the only diagnostic of the rule.
  Future<String> applyFix() async {
    final diagnostic = result.diagnostics.singleWhere(
      (candidate) => candidate.diagnosticCode.lowerCaseName == rule.name,
    );
    final s = await session;
    final library = await s.getResolvedLibrary(result.path);
    if (library is! ResolvedLibraryResult) fail('$library is not resolved.');
    final context = CorrectionProducerContext.createResolved(
      libraryResult: library,
      unitResult: result,
      diagnostic: diagnostic,
      selectionOffset: diagnostic.offset,
      selectionLength: diagnostic.length,
    );
    final changeBuilder = ChangeBuilder(session: s);
    await WriteNullHelper(context: context).compute(changeBuilder);
    final edits = changeBuilder.sourceChange.edits;
    if (edits.isEmpty) fail('The fix produced no edit.');
    return SourceEdit.applySequence(result.content, edits.single.edits);
  }
}
