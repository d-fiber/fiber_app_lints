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
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/strings/app_strings.dart';
import 'package:fiber_app_lints/src/fixes/strings/strings_edits.dart';
import 'package:fiber_app_lints/src/strings/sharing/common_strings.dart';
import 'package:fiber_app_lints/src/strings/sharing/repeated_string.dart';
import 'package:fiber_app_lints/src/strings/sharing/string_chains.dart';
import 'package:fiber_app_lints/src/strings/usage/string_usage.dart';

/// The quick fix of `repeated_string`: moves the rows with the texts of
/// the chain to one row of `common`, renames every chain of `lib/` and
/// `test/` that read them, and writes `lib/gen/strings.g.dart` again, as
/// `fiber strings common` does for one text.
///
/// It changes several files, so a run that keeps the edits of one file,
/// such as `fiber_app:fix`, gets nothing from it: `fiber strings common`
/// is the command for that.
///
/// It offers nothing when some code reads a group of the moved rows whole,
/// as `final texts = S.tasks;`, since renaming could not reach that code.
final class MoveToCommon extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.moveToCommon',
    DartFixKindPriority.standard,
    'Move to {0} and rename every use',
  );
  String _target = '';

  /// The fix for the diagnostic of [context].
  MoveToCommon({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  List<String> get fixArguments => <String>[_target];

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    if (applyingBulkFixes) return;
    final strings = AppStrings.of(resourceProvider.getFile(file));
    if (strings == null) return;
    final offset = diagnosticOffset ?? selectionOffset;
    final usage = StringChains.of(unitResult.content).chains
        .where((chain) => chain.offset == offset)
        .map((chain) => chain.usage)
        .firstOrNull;
    if (usage is! SingleStringUsage) return;
    final family = strings.repeated
        .where((family) => family.moved.contains(usage.key))
        .firstOrNull;
    if (family == null) return;
    final files = <File, String>{
      for (final dart in strings.dartFiles(const <String>['lib', 'test']))
        dart: dart.path == file ? unitResult.content : dart.readAsStringSync(),
    };
    final groups = family.moved.map((key) => key.group).toSet();
    if (files.values.any(
      (source) => StringChains.of(source).wholeGroups.any(groups.contains),
    )) {
      return;
    }
    final moved = CommonStrings.of(
      csv: strings.csv,
      repeated: <RepeatedString>[family],
    );
    _target = family.target.chain;
    await StringsEdits(strings).write(builder: builder, csv: moved.csv);
    for (final MapEntry(key: dart, value: source) in files.entries) {
      final replacements = StringChains.of(source)
          .replacementsFor(moved.renames);
      if (replacements.isEmpty) continue;
      await builder.addGenericFileEdit(dart.path, (builder) {
        for (final replacement in replacements) {
          builder.addSimpleReplacement(
            SourceRange(replacement.offset, replacement.length),
            replacement.replacement,
          );
        }
      });
    }
  }
}
