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
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
// `ExpectedDiagnostic` is not exported by the public library.
// ignore: implementation_imports
import 'package:analyzer_testing/src/analysis_rule/pub_package_resolution.dart'
    show ExpectedDiagnostic;
import 'package:test/test.dart';

import 'flutter_stub.dart';
import 'provider_api_stub.dart';
import 'sample_models.dart';

/// Creates a fix or an assist of the plugin for a [context], as the plugin
/// registers them (`AddSelect.new`).
typedef ResolvedProducerFactory = ResolvedCorrectionProducer Function({
  required CorrectionProducerContext context,
});

/// A test of one rule of the plugin, against the stubs of Flutter and
/// `provider` ([flutterStub], [providerApiStub]).
///
/// A subclass sets `rule` in `setUp`, writes code with [source],
/// [stateSource] or [feedSource], and locates the expected diagnostics with
/// [at]. Fixes and assists run with [applyFix] and [applyAssist].
abstract base class ProviderRuleTest extends AnalysisRuleTest {
  @override
  void setUp() {
    // Must be registered before `super.setUp()` writes package_config.json.
    newPackage('fiber_app')
      ..addFile('lib/src/provider/flutter.dart', flutterStub)
      ..addFile('lib/src/provider/api.dart', providerApiStub)
      ..addFile(
        'lib/fiber_app.dart',
        "export 'src/provider/api.dart';\nexport 'src/provider/flutter.dart';\n",
      );
    super.setUp();
  }

  /// Wraps [body] (code using `ProviderCounter`) into a full test library.
  String source(String body) => '$viewModel\n$body';

  /// Wraps [body] (code using `ProviderServer`) into a full test library.
  String stateSource(String body) => '$serverModel\n$body';

  /// Wraps [body] (code using `ProviderFeed`) into a full test library.
  String feedSource(String body) => '$feedModel\n$body';

  /// Resolves [code] as the test file (into `result`), without checking
  /// diagnostics, e.g. before [applyAssist].
  Future<void> resolveCode(String code) async {
    newFile(testFilePath, code);
    result = await resolveFile(testFilePath);
  }

  /// Expected diagnostic of the rule under test on the [occurrence]-th
  /// occurrence of [snippet] in [code].
  ///
  /// Occurrences in the sample model that starts [code] ([viewModel],
  /// [serverModel], [feedModel]) are skipped.
  ExpectedDiagnostic at({
    required String code,
    required String snippet,
    int occurrence = 0,
    Pattern? correctionContains,
    List<Pattern> messageContainsAll = const [],
  }) {
    return lint(
      _offsetOf(code: code, snippet: snippet, occurrence: occurrence),
      snippet.length,
      correctionContains: correctionContains,
      messageContainsAll: messageContainsAll,
    );
  }

  /// Applies the fix produced by [producer] for the single diagnostic of the
  /// rule under test in [result] (set by `assertDiagnostics`) and returns the
  /// fixed source.
  Future<String> applyFix(ResolvedProducerFactory producer) async {
    final diagnostic = result.diagnostics.singleWhere(
      (Diagnostic d) => d.diagnosticCode.lowerCaseName == rule.name,
    );
    final fixed = await _apply(
      producer: producer,
      selection: SourceRange(diagnostic.offset, diagnostic.length),
      diagnostic: diagnostic,
    );
    if (fixed == null) fail('The fix produced no edit.');
    return fixed;
  }

  /// Applies the assist produced by [producer] with the cursor at the
  /// [occurrence]-th occurrence of [snippet] in the last analyzed source
  /// (set by `assertDiagnostics` / `assertNoDiagnostics`). Returns the new
  /// source, or null when the assist is not offered there.
  Future<String?> applyAssist({
    required ResolvedProducerFactory producer,
    required String snippet,
    int occurrence = 0,
  }) async {
    final offset = _offsetOf(
      code: result.content,
      snippet: snippet,
      occurrence: occurrence,
    );
    return _apply(
      producer: producer,
      selection: SourceRange(offset, 0),
      diagnostic: null,
    );
  }

  Future<String?> _apply({
    required ResolvedProducerFactory producer,
    required SourceRange selection,
    required Diagnostic? diagnostic,
  }) async {
    final s = await session;
    final library = await s.getResolvedLibrary(result.path);
    if (library is! ResolvedLibraryResult) fail('$library is not resolved.');
    final context = CorrectionProducerContext.createResolved(
      libraryResult: library,
      unitResult: result,
      diagnostic: diagnostic,
      selectionOffset: selection.offset,
      selectionLength: selection.length,
    );
    final changeBuilder = ChangeBuilder(session: s);
    await producer(context: context).compute(changeBuilder);
    final edits = changeBuilder.sourceChange.edits;
    if (edits.isEmpty) return null;
    return SourceEdit.applySequence(result.content, edits.single.edits);
  }

  /// The offset of the [occurrence]-th [snippet] in [code], after the
  /// sample model that starts it.
  static int _offsetOf({
    required String code,
    required String snippet,
    required int occurrence,
  }) {
    var offset = _modelLength(code) - 1;
    for (var i = 0; i <= occurrence; i++) {
      offset = code.indexOf(snippet, offset + 1);
      if (offset < 0) fail('"$snippet" #$occurrence not found');
    }
    return offset;
  }

  static int _modelLength(String code) {
    for (final model in [serverModel, viewModel, feedModel]) {
      if (code.startsWith(model)) return model.length;
    }
    return 0;
  }
}
