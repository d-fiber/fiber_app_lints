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
import 'package:analyzer/file_system/file_system.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:fiber_lint_foundation/src/lint.dart';

/// Runs a quick fix on the first lint of a file, as the editor does when
/// it is picked, and gives back every file it writes, since the fixes of
/// the texts change the CSV file, the generated getters and other files:
///
/// ```dart
/// final files = await EditorFix(result).apply(
///   factory: MoveToCommon.new,
///   provider: resourceProvider,
/// );
/// expect(files[csvPath], contains('common;settings'));
/// ```
final class EditorFix {
  /// The resolved file whose first lint is fixed.
  final ResolvedUnitResult unit;

  /// A fix of the first lint of [unit].
  const EditorFix(this.unit);

  /// The text of each file [factory] changes, by path, once its edits are
  /// applied: empty when the fix writes nothing.
  Future<Map<String, String>> apply({
    required FixFactory factory,
    required ResourceProvider provider,
  }) async {
    final library = await unit.session.getResolvedLibraryContaining(unit.path);
    final diagnostic = unit.diagnostics.firstWhere(
      (diagnostic) => diagnostic.diagnosticCode.type.name == 'LINT',
    );
    final producer = factory(
      context: CorrectionProducerContext.createResolved(
        libraryResult: library as ResolvedLibraryResult,
        unitResult: unit,
        diagnostic: diagnostic,
        selectionOffset: diagnostic.offset,
        selectionLength: diagnostic.length,
      ),
    );
    final builder = ChangeBuilder(session: unit.session);
    await producer.compute(builder);
    return <String, String>{
      for (final fileEdit in builder.sourceChange.edits)
        fileEdit.file: SourceEdit.applySequence(
          _textOf(provider.getFile(fileEdit.file)),
          fileEdit.edits,
        ),
    };
  }

  static String _textOf(File file) =>
      file.exists ? file.readAsStringSync() : '';
}
