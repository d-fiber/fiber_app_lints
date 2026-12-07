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
import 'package:fiber_app_lints/src/strings/naming/dart_identifier.dart';
import 'package:fiber_app_lints/src/strings/naming/words.dart';
import 'package:fiber_app_lints/src/strings/table/keys/group_name.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_id.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_key.dart';
import 'package:fiber_app_lints/src/strings/table/reading/key_column.dart';
import 'package:fiber_app_lints/src/strings/table/string_table.dart';

/// Strings written twice: rows whose texts are the same in every
/// language, such as `tasks;settings;Settings;Réglages` and
/// `settings;title;Settings;Réglages`. They become one row of the group
/// `common`, the [target], so a text shared by several screens is
/// translated once.
///
/// ```dart
/// final repeated = RepeatedString.allIn(StringTable.parse(csv));
/// // [S.tasks.settings, S.settings.title] -> S.common.settings
/// ```
final class RepeatedString {
  /// The group shared texts go to.
  static const GroupName common = GroupName('common');

  /// The strings with the same texts, in the order of the CSV file.
  final List<StringKey> keys;

  /// The one string they become.
  final StringKey target;

  /// The id of [target] as the CSV file writes it, `sign_in` for `signIn`.
  final String targetCell;

  /// Their texts, one per language.
  final List<String> texts;

  /// The strings of [keys], moved to [target].
  const RepeatedString({
    required this.keys,
    required this.target,
    required this.targetCell,
    required this.texts,
  });

  /// The strings of [keys] other than [target], which the code reads
  /// through [target] once they are moved.
  List<StringKey> get moved => <StringKey>[
    for (final key in keys)
      if (key != target) key,
  ];

  /// Every text of [table] written on more than one row. A row with no text
  /// at all repeats nothing.
  static List<RepeatedString> allIn(StringTable table) {
    final families = <String, List<StringKey>>{};
    final textsOf = <String, List<String>>{};
    for (final group in table.groups) {
      for (final string in group.strings) {
        if (string.texts.every((text) => text.trim().isEmpty)) continue;
        final texts = <String>[for (final text in string.texts) text.trim()];
        final family = texts.join('\u0000');
        families
            .putIfAbsent(family, () => <StringKey>[])
            .add(StringKey(group: group.name, id: string.id));
        textsOf[family] = texts;
      }
    }
    final taken = <StringId>{
      for (final group in table.groups)
        if (group.name == common)
          for (final string in group.strings) string.id,
    };
    return <RepeatedString>[
      for (final MapEntry(key: family, value: keys) in families.entries)
        if (keys.length > 1)
          RepeatedString._of(
            table: table,
            keys: keys,
            texts: textsOf[family]!,
            taken: taken,
          ),
    ];
  }

  factory RepeatedString._of({
    required StringTable table,
    required List<StringKey> keys,
    required List<String> texts,
    required Set<StringId> taken,
  }) {
    for (final key in keys) {
      if (key.group == common) {
        return RepeatedString(
          keys: keys,
          target: key,
          targetCell: KeyColumn.id.cellOf(table.rows[key]!),
          texts: texts,
        );
      }
    }
    final cell = <String>[
      ?_cellFromText(texts.firstWhere((text) => text.isNotEmpty)),
      for (final key in keys) KeyColumn.id.cellOf(table.rows[key]!),
      for (final key in keys) _groupAndIdCell(table.rows[key]!),
    ].firstWhere((cell) => !taken.contains(StringId(lowerCamelCase(cell))));
    final id = StringId(lowerCamelCase(cell));
    taken.add(id);
    return RepeatedString(
      keys: keys,
      target: StringKey(group: common, id: id),
      targetCell: cell,
      texts: texts,
    );
  }

  static String _groupAndIdCell(CsvRow row) =>
      '${KeyColumn.group.cellOf(row)}_${KeyColumn.id.cellOf(row)}';

  /// `settings` for `Settings`, `sync_now` for `Sync now`: a text of at
  /// most three plain words names its string, a longer one does not.
  static String? _cellFromText(String text) {
    final words = text.toLowerCase().split(RegExp(r'\s+'));
    if (words.length > _wordsInName || !words.every(_plainWord.hasMatch)) {
      return null;
    }
    final cell = words.join('_');
    return isDartIdentifier(lowerCamelCase(cell)) ? cell : null;
  }

  static const int _wordsInName = 3;
  static final RegExp _plainWord = RegExp(r'^[a-z]+$');
}
