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

import 'package:fiber_app_lints/src/strings/csv/reading/csv_parsing.dart';
import 'package:fiber_app_lints/src/strings/sharing/repeated_string.dart';
import 'package:fiber_app_lints/src/strings/sharing/source_replacement.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_key.dart';
import 'package:fiber_app_lints/src/strings/table/string_table.dart';

/// The CSV file once repeated strings are moved to the group `common`: one
/// row for each text, and the keys the code must read instead of the old
/// ones.
///
/// ```dart
/// final moved = CommonStrings.of(csv: csv, repeated: RepeatedString.allIn(table));
/// // tasks;settings;Settings;Réglages and settings;title;Settings;Réglages
/// // become common;settings;Settings;Réglages, and renames maps
/// // S.tasks.settings and S.settings.title to S.common.settings.
/// ```
final class CommonStrings {
  /// The text of the CSV file after the move.
  final String csv;

  /// The table of [csv].
  final StringTable table;

  /// The old key of each moved string, mapped to its key in `common`.
  final Map<StringKey, StringKey> renames;

  const CommonStrings._({
    required this.csv,
    required this.table,
    required this.renames,
  });

  /// [csv] with each of [repeated] moved to its row of `common`. The new
  /// row goes after the last row of `common`, or after the header when
  /// there is none; every other character of the file is kept.
  factory CommonStrings.of({
    required String csv,
    required List<RepeatedString> repeated,
  }) {
    var text = csv;
    final renames = <StringKey, StringKey>{};
    for (final string in repeated) {
      text = _moved(csv: text, string: string);
      for (final key in string.moved) {
        renames[key] = string.target;
      }
    }
    return CommonStrings._(
      csv: text,
      table: StringTable.parse(text),
      renames: renames,
    );
  }

  static String _moved({required String csv, required RepeatedString string}) {
    final table = StringTable.parse(csv);
    final replacements = <SourceReplacement>[
      for (final key in string.moved)
        if (table.rows[key] case final row?)
          SourceReplacement(
            offset: row.start,
            length: row.end - row.start,
            replacement: '',
          ),
    ];
    if (!table.rows.containsKey(string.target)) {
      final first = table.rows[string.keys.first]!;
      final raw = csv.substring(first.start, first.end);
      final texts = raw.substring(raw.indexOf(';', raw.indexOf(';') + 1));
      final lineBreak = raw.endsWith('\r\n') ? '\r\n' : '\n';
      final after = _insertionPoint(csv: csv, table: table);
      final needsBreak = after > 0 && !csv.substring(0, after).endsWith('\n');
      replacements.add(
        SourceReplacement(
          offset: after,
          length: 0,
          replacement: <String>[
            if (needsBreak) lineBreak,
            '${RepeatedString.common};${string.targetCell}',
            texts.trimRight(),
            lineBreak,
          ].join(),
        ),
      );
    }
    return SourceReplacement.applied(text: csv, replacements: replacements);
  }

  static int _insertionPoint({
    required String csv,
    required StringTable table,
  }) {
    var after = -1;
    for (final MapEntry(:key, value: row) in table.rows.entries) {
      if (key.group == RepeatedString.common && row.end > after) {
        after = row.end;
      }
    }
    if (after >= 0) return after;
    final header = parseCsvRows(csv).firstWhere((row) => !row.isBlank);
    return header.end;
  }
}
