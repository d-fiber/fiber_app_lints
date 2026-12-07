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
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/strings/app_strings.dart';
import 'package:fiber_app_lints/src/fixes/strings/strings_edits.dart';
import 'package:fiber_app_lints/src/strings/csv/rows/csv_row.dart';
import 'package:fiber_app_lints/src/strings/csv/rows/row_removal.dart';
import 'package:fiber_app_lints/src/strings/table/keys/group_name.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_id.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_key.dart';

/// The quick fix of `unused_string`: removes the row of the string the
/// diagnostic names from the CSV file, every other character kept, and
/// writes `lib/gen/strings.g.dart` again. A run of fixes over the files,
/// such as `fiber_app:fix`, gets nothing from it: `fiber strings clean`
/// is the command for that.
final class RemoveUnusedString extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.removeUnusedString',
    DartFixKindPriority.standard,
    'Remove the row of {0} from strings.csv',
  );
  static final RegExp _chain = RegExp(r'S\.(\w+)\.(\w+)');
  String _chainText = '';

  /// The fix for the diagnostic of [context].
  RemoveUnusedString({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  List<String> get fixArguments => <String>[_chainText];

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    if (applyingBulkFixes) return;
    final message = diagnostic?.problemMessage.messageText(includeUrl: false);
    final match = message == null ? null : _chain.firstMatch(message);
    final strings = AppStrings.of(resourceProvider.getFile(file));
    if (match == null || strings == null) return;
    final key = StringKey(
      group: GroupName(match.group(1)!),
      id: StringId(match.group(2)!),
    );
    final row = strings.table.rows[key];
    if (row == null) return;
    _chainText = key.chain;
    await StringsEdits(strings).write(
      builder: builder,
      csv: withoutRows(csv: strings.csv, rows: <CsvRow>[row]),
    );
  }
}
