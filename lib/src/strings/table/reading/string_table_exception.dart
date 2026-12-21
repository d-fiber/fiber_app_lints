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
import 'package:fiber_app_lints/src/strings/table/keys/group_name.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_key.dart';
import 'package:fiber_app_lints/src/strings/table/reading/key_column.dart';
import 'package:fiber_app_lints/src/strings/table/variables/string_variable.dart';
import 'package:fiber_app_lints/src/strings/table/variables/variable_mistake.dart';

/// A CSV file whose cells are well quoted but do not describe strings the
/// generator can write without guessing.
///
/// Each case names the line to fix, except an empty file, and tells how to
/// fix it. It is a [FormatException]: the commands print its message after
/// the path of the file and exit with 65.
sealed class StringTableException extends FormatException {
  StringTableException(super.message);
}

/// A file with no row, or blank rows only.
final class EmptyCsvFile extends StringTableException {
  /// The refusal of an empty file.
  EmptyCsvFile() : super('The CSV file is empty.');
}

/// A first row that is not `group;id` followed by at least one language.
///
/// A file separated by commas reads as a header of one cell holding
/// commas; the message then tells to export the spreadsheet with `;`.
final class InvalidHeader extends StringTableException {
  /// The refused header.
  final CsvRow row;
  static const String _commaHint =
      ' The cells must be separated by ;, not by ,: export the spreadsheet '
      'with ; as separator.';

  /// The refusal of the header [row].
  InvalidHeader(this.row)
    : super(
        'Line ${row.line}: the first row must be group;id followed by at '
        'least one language (group;id;en;fr).'
        '${_looksSeparatedByCommas(row) ? _commaHint : ''}',
      );

  static bool _looksSeparatedByCommas(CsvRow row) {
    final cells = row.filledCells;
    return cells.length == 1 && cells.single.contains(',');
  }
}

/// An empty language cell between two languages of the header
/// (`group;id;en;;fr`).
final class EmptyLanguage extends StringTableException {
  /// The header holding the empty language.
  final CsvRow row;

  /// The refusal of the header [row].
  EmptyLanguage(this.row)
    : super(
        'Line ${row.line}: a language of the first row is empty: name it, or '
        'remove its column.',
      );
}

/// A language of the header that a Flutter `Locale` cannot hold
/// (`english`, `sl-rozaj`).
final class UnsupportedLanguageColumn extends StringTableException {
  /// The header holding the language.
  final CsvRow row;

  /// Why the language is refused.
  final UnsupportedLanguageTag cause;

  /// The refusal of the language [cause] names, in the header [row].
  UnsupportedLanguageColumn({required this.row, required this.cause}) : super('Line ${row.line}: ${cause.message}');
}

/// A language written twice in the header, maybe spelled differently
/// (`pt_BR` and `pt-br`), which would give two enum values of the same
/// name.
final class RepeatedLanguage extends StringTableException {
  /// The header holding the language twice.
  final CsvRow row;

  /// The second spelling of the language, as written.
  final String name;

  /// The refusal of the second [name] of a language in the header [row].
  RepeatedLanguage({required this.row, required this.name})
    : super('Line ${row.line}: the language "$name" appears twice in the first row.');
}

/// A row with more filled cells than the header, which is most often a
/// text holding a `;` that should have been quoted.
final class TooManyCells extends StringTableException {
  /// The refused row.
  final CsvRow row;

  /// The number of cells of the header: `group`, `id` and the languages.
  final int headerWidth;

  /// The refusal of [row], under a header of [headerWidth] cells.
  TooManyCells({required this.row, required this.headerWidth})
    : super(
        'Line ${row.line} has ${row.filledCells.length} cells, but the header '
        'has $headerWidth: quote a text that holds a ;.',
      );
}

/// A row without a group or without an id.
final class MissingKeyCell extends StringTableException {
  /// The refused row.
  final CsvRow row;

  /// The empty column.
  final KeyColumn column;

  /// The refusal of [row], whose [column] is empty.
  MissingKeyCell({required this.row, required this.column}) : super('Line ${row.line} has no ${column.name}.');
}

/// A group or an id that cannot name a Dart member, even in lowerCamelCase:
/// a keyword (`class`), a leading digit (`1st`), accents (`café`), or,
/// for `requireKeysInSnakeCase`, that is not written in snake_case
/// (`signIn`, `sign-in`).
final class InvalidKeyName extends StringTableException {
  /// The refused row.
  final CsvRow row;

  /// The column that cannot name a member.
  final KeyColumn column;

  /// The refusal of [row], whose [column] cannot name a member.
  InvalidKeyName({required this.row, required this.column})
    : super(
        'Line ${row.line}: the ${column.name} "${column.cellOf(row)}" cannot '
        'name a Dart member: use letters, digits and _, starting with a '
        'letter, and no Dart keyword.',
      );

  /// The refusal of [row], whose [column] is not written in snake_case,
  /// such as `signIn`: the getter is the lowerCamelCase form of
  /// [snakeCase], so `dart run fiber_app:fix` rewrites the file and no code
  /// changes.
  InvalidKeyName.notSnakeCase({required this.row, required this.column, required String snakeCase})
    : super(
        'Line ${row.line}: the ${column.name} "${column.cellOf(row)}" is not '
        'in snake_case: write "$snakeCase" (lowercase letters, digits and _, '
        'starting with a letter), or run dart run fiber_app:fix. Its getter '
        'stays the same.',
      );
}

/// A group named like a member `S` already has (`current`, `of`), or like
/// a name `S` reads in its own code (`int`, `identical`).
final class GroupTakenByS extends StringTableException {
  /// The refused row.
  final CsvRow row;

  /// The name the group would have in the code.
  final GroupName group;

  /// The refusal of [row], whose group would be the field [group] of `S`.
  GroupTakenByS({required this.row, required this.group})
    : super(
        'Line ${row.line}: the group "${KeyColumn.group.cellOf(row)}" would be '
        'S.$group, ${_whyTaken(group)}: rename the group.',
      );

  static String _whyTaken(GroupName group) {
    if (GroupName.namesReadByS.contains(group)) {
      return 'which would hide the name $group that the code of S reads '
          '(${GroupName.namesReadByS.join(', ')})';
    }
    return 'which S already has '
        '(${GroupName.membersOfS.map((member) => 'S.$member').join(', ')})';
  }
}

/// An id twice in the same group, maybe spelled differently (`sign_in` and
/// `signIn`), which would give two getters of the same name.
///
/// The same id in two groups is fine: they are two getters of two classes.
final class DuplicateId extends StringTableException {
  /// The refused row.
  final CsvRow row;

  /// The key both rows give.
  final StringKey key;

  /// The row that holds the key first.
  final CsvRow firstRow;

  /// The refusal of [row], whose [key] is already the one of the row on
  /// [firstRow].
  DuplicateId({required this.row, required this.key, required this.firstRow})
    : super(
        'Line ${row.line}: the id "${KeyColumn.id.cellOf(row)}" '
        '(${key.chain} in the code) is already in the group '
        '"${KeyColumn.group.cellOf(row)}", on line ${firstRow.line}. An id '
        'can be in several groups, but only once in each.',
      );
}

/// A text whose variable cannot be generated: a prefix that names no type
/// (`{b_isOn}`), a name that cannot name a parameter (`{s_class}`), or one
/// name written with two types.
final class InvalidVariable extends StringTableException {
  /// The row holding the text.
  final CsvRow row;

  /// The string of the row.
  final StringKey key;

  /// The language of the text.
  final LanguageTag language;

  /// What is wrong with the variable.
  final VariableMistake mistake;

  /// The refusal of the [language] text of [key], on [row], for [mistake].
  InvalidVariable({required this.row, required this.key, required this.language, required this.mistake})
    : super('Line ${row.line}: the $language text of $key ${mistake.reason}.');
}

/// A text that does not write the same variables as the fallback text of
/// its string: one missing, one more, or one with another type. Every
/// language of a string gives the same parameters, in any order.
final class MismatchedVariables extends StringTableException {
  /// The row holding the text.
  final CsvRow row;

  /// The string of the row.
  final StringKey key;

  /// The language of the text that differs.
  final LanguageTag language;

  /// The variable that differs, as [language] writes it, or as the
  /// fallback text writes it when [language] lacks it.
  final StringVariable variable;

  /// The language of the fallback text, which the others follow.
  final LanguageTag reference;

  /// The refusal of the [language] text of [key], which lacks [variable]
  /// that the [reference] text writes.
  MismatchedVariables.missing({
    required this.row,
    required this.key,
    required this.language,
    required this.variable,
    required this.reference,
  }) : super(
         'Line ${row.line}: the $language text of $key does not write $variable, which the $reference text '
         'writes: every language of a string writes the same variables.',
       );

  /// The refusal of the [language] text of [key], which writes [variable]
  /// that the [reference] text does not.
  MismatchedVariables.extra({
    required this.row,
    required this.key,
    required this.language,
    required this.variable,
    required this.reference,
  }) : super(
         'Line ${row.line}: the $language text of $key writes $variable, which the $reference text does not: '
         'every language of a string writes the same variables.',
       );

  /// The refusal of the [language] text of [key], which writes [variable]
  /// with another type than the [reference] text, which writes [expected].
  MismatchedVariables.retyped({
    required this.row,
    required this.key,
    required this.language,
    required this.variable,
    required this.reference,
    required StringVariable expected,
  }) : super(
         'Line ${row.line}: the $language text of $key writes $variable, but the $reference text writes '
         '$expected: a variable has the same type in every language.',
       );
}
