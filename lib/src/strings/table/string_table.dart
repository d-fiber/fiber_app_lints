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
import 'package:fiber_app_lints/src/strings/csv/rows/csv_row.dart';
import 'package:fiber_app_lints/src/strings/languages/language_tag.dart';
import 'package:fiber_app_lints/src/strings/table/keys/group_name.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_key.dart';
import 'package:fiber_app_lints/src/strings/table/reading/string_row.dart';
import 'package:fiber_app_lints/src/strings/table/reading/string_table_exception.dart';
import 'package:fiber_app_lints/src/strings/table/reading/table_header.dart';
import 'package:fiber_app_lints/src/strings/table/string_group.dart';
import 'package:fiber_app_lints/src/strings/table/translated_string.dart';

/// The strings of a CSV file, by group then by id, read and checked.
///
/// The file has a header `group;id;<language>;<language>...`, then one row
/// per string:
///
/// ```csv
/// group;id;en;fr
/// common;next;Next;Suivant
/// auth;next;Next;Suivant
/// ```
///
/// The same id may be in two groups (`common.next` and `auth.next`); twice
/// in the same group, it is refused.
final class StringTable {
  /// The languages, in the order of the columns. The first one is used
  /// when the phone has none of them.
  final List<LanguageTag> languages;

  /// The groups, in the order of the file, each with its strings.
  final List<StringGroup> groups;

  /// The row of each string in the file, to remove it with `withoutRows`.
  final Map<StringKey, CsvRow> rows;

  const StringTable._({
    required this.languages,
    required this.groups,
    required this.rows,
  });

  /// The strings of [csv].
  ///
  /// Blank rows are skipped wherever they are. Throws a [FormatException]
  /// naming the line, and telling how to fix it, at the first mistake: a
  /// broken quoting (a `CsvSyntaxException`), an empty file, a wrong header
  /// or row (a [StringTableException]), or an id twice in a group (a
  /// [DuplicateId], also when two spellings like `sign_in` and `sign-in`
  /// give the same getter).
  factory StringTable.parse(String csv) {
    final rows = [
      for (final row in parseCsvRows(csv))
        if (!row.isBlank) row,
    ];
    if (rows.isEmpty) {
      throw EmptyCsvFile();
    }
    final header = TableHeader.read(rows.first);
    final strings = <StringKey, StringRow>{};
    for (final row in rows.skip(1)) {
      final string = StringRow.read(row: row, header: header);
      if (strings[string.key] case final first?) {
        throw DuplicateId(row: row, key: string.key, firstRow: first.source);
      }
      strings[string.key] = string;
    }
    return StringTable._(
      languages: header.languages,
      groups: _groupsOf(strings.values),
      rows: Map.unmodifiable({
        for (final string in strings.values) string.key: string.source,
      }),
    );
  }

  /// How many strings the table holds, every group together.
  int get stringCount =>
      groups.fold(0, (count, group) => count + group.strings.length);

  /// The groups of [strings], each in the place of its first string, its
  /// strings in the order of the file.
  static List<StringGroup> _groupsOf(Iterable<StringRow> strings) {
    final groups = <GroupName, List<TranslatedString>>{};
    for (final string in strings) {
      groups.putIfAbsent(string.key.group, () => []).add(string.string);
    }
    return [
      for (final MapEntry(key: name, value: strings) in groups.entries)
        StringGroup(name: name, strings: List.unmodifiable(strings)),
    ];
  }
}
