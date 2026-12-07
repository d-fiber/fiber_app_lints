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

import 'package:analyzer/file_system/file_system.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:fiber_app_lints/src/analysis/strings/app_strings.dart';
import 'package:fiber_app_lints/src/strings/table/string_table.dart';

/// The edits the quick fixes of the texts share: the CSV file and the
/// generated getters written whole, as `fiber strings` writes them.
///
/// ```dart
/// await StringsEdits(strings).write(builder: builder, csv: newCsv);
/// ```
final class StringsEdits {
  /// The texts of the app being changed.
  final AppStrings strings;

  /// The edits of [strings].
  const StringsEdits(this.strings);

  /// Replaces the CSV file with [csv], and the generated getters with the
  /// ones of its table.
  Future<void> write({
    required ChangeBuilder builder,
    required String csv,
  }) async {
    await _replaceWhole(builder: builder, file: strings.csvFile, text: csv);
    await _replaceWhole(
      builder: builder,
      file: strings.generatedFile,
      text: AppStrings.generatedFor(StringTable.parse(csv)),
    );
  }

  /// Replaces the whole text of [file], created when missing, with [text].
  static Future<void> _replaceWhole({
    required ChangeBuilder builder,
    required File file,
    required String text,
  }) async {
    final old = file.exists ? file.readAsStringSync() : '';
    if (old == text) return;
    await builder.addGenericFileEdit(file.path, (builder) {
      builder.addSimpleReplacement(SourceRange(0, old.length), text);
    });
  }
}
