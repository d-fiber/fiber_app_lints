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

import 'package:fiber_app_lints/src/strings/csv/rows/csv_row.dart';
import 'package:fiber_app_lints/src/strings/languages/language_tag.dart';
import 'package:fiber_app_lints/src/strings/languages/unsupported_language_tag.dart';
import 'package:fiber_app_lints/src/strings/table/reading/key_column.dart';
import 'package:fiber_app_lints/src/strings/table/reading/string_table_exception.dart';

/// The first row of the CSV file that is not blank: `group;id`, then one
/// language per column (`group;id;en;fr`).
final class TableHeader {
  /// The languages, in the order of the columns.
  final List<LanguageTag> languages;

  const TableHeader._(this.languages);

  /// The header [row].
  ///
  /// Empty cells at the end of the row are ignored, and every cell is
  /// trimmed. Throws an [InvalidHeader] when the row does not start with
  /// `group;id` followed by a language, an [EmptyLanguage] for an empty cell
  /// between two languages, an [UnsupportedLanguageColumn] for a cell that
  /// is not a BCP 47 tag a `Locale` can hold, and a [RepeatedLanguage] for
  /// two names of the same language (`pt_BR` and `pt-br`).
  factory TableHeader.read(CsvRow row) {
    final cells = [for (final cell in row.filledCells) cell.trim()];
    if (!_startsWithKeyColumns(cells)) {
      throw InvalidHeader(row);
    }
    final memberNames = <String>{};
    final languages = <LanguageTag>[];
    for (final name in cells.skip(KeyColumn.values.length)) {
      if (name.isEmpty) {
        throw EmptyLanguage(row);
      }
      final language = _languageIn(row: row, name: name);
      if (!memberNames.add(language.memberName)) {
        throw RepeatedLanguage(row: row, name: name);
      }
      languages.add(language);
    }
    return TableHeader._(languages);
  }

  /// The number of columns: the key columns, then one per language.
  int get width => KeyColumn.values.length + languages.length;

  /// Whether [cells] are the names of the key columns, followed by at least
  /// one more.
  static bool _startsWithKeyColumns(List<String> cells) =>
      cells.length > KeyColumn.values.length &&
      KeyColumn.values.every((column) => cells[column.index] == column.name);

  /// The language [name] of the header [row].
  static LanguageTag _languageIn({required CsvRow row, required String name}) {
    try {
      return LanguageTag.parse(name);
    } on UnsupportedLanguageTag catch (cause) {
      throw UnsupportedLanguageColumn(row: row, cause: cause);
    }
  }
}
