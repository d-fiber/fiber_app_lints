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
import 'package:fiber_app_lints/src/strings/naming/dart_identifier.dart';
import 'package:fiber_app_lints/src/strings/naming/words.dart';
import 'package:fiber_app_lints/src/strings/table/keys/group_name.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_id.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_key.dart';
import 'package:fiber_app_lints/src/strings/table/reading/key_column.dart';
import 'package:fiber_app_lints/src/strings/table/reading/string_table_exception.dart';
import 'package:fiber_app_lints/src/strings/table/reading/table_header.dart';
import 'package:fiber_app_lints/src/strings/table/translated_string.dart';
import 'package:fiber_app_lints/src/strings/table/variables/string_template.dart';
import 'package:fiber_app_lints/src/strings/table/variables/string_variable.dart';
import 'package:fiber_app_lints/src/strings/table/variables/variable_mistake.dart';

/// A row of the CSV file after the header, read as one string: its key and
/// its texts.
final class StringRow {
  /// The row of the file, to name its line or remove it.
  final CsvRow source;

  /// The group and the id of the string.
  final StringKey key;

  /// The string, with its text in each language of the header.
  final TranslatedString string;

  const StringRow._({required this.source, required this.key, required this.string});

  /// The string [row] holds, under [header].
  ///
  /// The group and the id are trimmed and written in lowerCamelCase
  /// (`sign_in` gives `signIn`); the texts are kept as written, a missing
  /// cell giving an empty text.
  ///
  /// Throws a [TooManyCells] when the row has more filled cells than the
  /// header, a [MissingKeyCell] without a group or an id, an
  /// [InvalidKeyName] when one cannot name a Dart member, and a
  /// [GroupTakenByS] for a group named like a member of `S` or a name it
  /// reads (`int`), an [InvalidVariable] for a variable of a text that
  /// cannot be generated, and a [MismatchedVariables] when the languages do
  /// not write the same variables.
  factory StringRow.read({required CsvRow row, required TableHeader header}) {
    if (row.filledCells.length > header.width) {
      throw TooManyCells(row: row, headerWidth: header.width);
    }
    final group = GroupName(_memberNameIn(row: row, column: KeyColumn.group));
    if (group.isTakenByS) {
      throw GroupTakenByS(row: row, group: group);
    }
    final id = StringId(_memberNameIn(row: row, column: KeyColumn.id));
    final key = StringKey(group: group, id: id);
    final texts = _textsIn(row: row, header: header);
    _checkVariables(row: row, header: header, key: key, texts: texts);
    return StringRow._(
      source: row,
      key: key,
      string: TranslatedString(id: id, texts: texts),
    );
  }

  /// Checks the variables of [texts], the texts of [key] on [row]: each
  /// can be generated, and every language writes those of the first text
  /// that is not empty, the fallback, with the same types.
  ///
  /// Throws an [InvalidVariable] for a variable that cannot be generated,
  /// and a [MismatchedVariables] for a text whose variables differ from the
  /// fallback.
  static void _checkVariables({
    required CsvRow row,
    required TableHeader header,
    required StringKey key,
    required List<String> texts,
  }) {
    final variablesOf = <LanguageTag, List<StringVariable>>{};
    for (var index = 0; index < texts.length; index++) {
      if (texts[index].isEmpty) continue;
      final language = header.languages[index];
      try {
        variablesOf[language] = StringTemplate.parse(texts[index]).variables;
      } on VariableMistake catch (mistake) {
        throw InvalidVariable(row: row, key: key, language: language, mistake: mistake);
      }
    }
    if (variablesOf.isEmpty) return;
    final MapEntry(key: reference, value: expected) = variablesOf.entries.first;
    final expectedByName = {for (final variable in expected) variable.name: variable};
    for (final MapEntry(key: language, value: variables) in variablesOf.entries.skip(1)) {
      for (final variable in variables) {
        final match = expectedByName[variable.name];
        if (match == null) {
          throw MismatchedVariables.extra(
            row: row,
            key: key,
            language: language,
            variable: variable,
            reference: reference,
          );
        }
        if (match.type != variable.type) {
          throw MismatchedVariables.retyped(
            row: row,
            key: key,
            language: language,
            variable: variable,
            reference: reference,
            expected: match,
          );
        }
      }
      final names = variables.map((variable) => variable.name).toSet();
      for (final variable in expected) {
        if (!names.contains(variable.name)) {
          throw MismatchedVariables.missing(
            row: row,
            key: key,
            language: language,
            variable: variable,
            reference: reference,
          );
        }
      }
    }
  }

  /// The cell of [column] in [row], as a member name in lowerCamelCase.
  ///
  /// Throws a [MissingKeyCell] when the cell is empty, and an
  /// [InvalidKeyName] when it cannot name a Dart member.
  static String _memberNameIn({required CsvRow row, required KeyColumn column}) {
    final cell = column.cellOf(row);
    if (cell.isEmpty) {
      throw MissingKeyCell(row: row, column: column);
    }
    final name = lowerCamelCase(cell);
    if (!isDartIdentifier(name)) {
      throw InvalidKeyName(row: row, column: column);
    }
    return name;
  }

  /// The cells of [row] under the languages of [header], an empty text for
  /// each cell the row stops before.
  static List<String> _textsIn({required CsvRow row, required TableHeader header}) {
    final cells = row.cells;
    return [
      for (var column = KeyColumn.values.length; column < header.width; column++)
        if (column < cells.length) cells[column] else '',
    ];
  }
}
