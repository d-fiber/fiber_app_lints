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

import 'package:fiber_app_lints/src/analysis/naming/text_name.dart';
import 'package:fiber_app_lints/src/strings/csv/reading/csv_parsing.dart';
import 'package:fiber_app_lints/src/strings/table/reading/key_column.dart';
import 'package:fiber_app_lints/src/strings/table/reading/string_table_exception.dart';

/// [csv], the text of a strings file, with each group and each id written
/// in snake_case, as the build of the strings wants them: `signIn` and
/// `sign-in` become `sign_in`. The getters stay the same, `S.auth.signIn`,
/// so the code that reads the strings does not change.
///
/// The header, the texts, a quoted key and a key whose snake_case form
/// would still be refused (`2fa`) are left as written. Returns [csv]
/// itself when nothing changes.
///
/// Throws like `parseCsv` when the quoting of [csv] is broken.
///
/// ```dart
/// keysInSnakeCase('group;id;en\nauth;signIn;Sign in\n'); // 'group;id;en\nauth;sign_in;Sign in\n'
/// ```
String keysInSnakeCase(String csv) {
  final rows = parseCsvRows(csv);
  final buffer = StringBuffer();
  var copied = 0;
  for (final row in rows.skip(1)) {
    if (row.isBlank) continue;
    final raw = csv.substring(row.start, row.end);
    final cells = raw.split(';');
    if (cells.length <= KeyColumn.values.length) continue;
    var isChanged = false;
    for (final column in KeyColumn.values) {
      final cell = cells[column.index];
      final written = cell.trim();
      if (written.isEmpty || written.startsWith('"') || TextName(written).isSnakeCase) continue;
      final fixed = TextName(TextName(written).snakeCase);
      if (!fixed.isValid) continue;
      cells[column.index] = cell.replaceFirst(written, fixed.text);
      isChanged = true;
    }
    if (!isChanged) continue;
    buffer
      ..write(csv.substring(copied, row.start))
      ..write(cells.join(';'));
    copied = row.end;
  }
  if (copied == 0) return csv;
  buffer.write(csv.substring(copied));
  return buffer.toString();
}

/// Checks that every group and every id of [csv], the text of a strings
/// file, is written in snake_case, as the build of the strings wants them,
/// before the file is read as a `StringTable`.
///
/// Throws an [InvalidKeyName] for the first key that is not, whose message
/// gives its snake_case form, and like `parseCsv` when the quoting of [csv]
/// is broken. An empty key is left to `StringTable.parse`, which refuses
/// it.
///
/// ```dart
/// requireKeysInSnakeCase('group;id;en\nauth;signIn;Sign in\n'); // throws: write "sign_in"
/// ```
void requireKeysInSnakeCase(String csv) {
  for (final row in parseCsvRows(csv).skip(1)) {
    if (row.isBlank) continue;
    for (final column in KeyColumn.values) {
      final key = TextName(column.cellOf(row));
      if (key.text.isEmpty || key.isSnakeCase) continue;
      throw InvalidKeyName.notSnakeCase(row: row, column: column, snakeCase: key.snakeCase);
    }
  }
}
