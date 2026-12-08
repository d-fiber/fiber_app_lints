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
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/strings/generation/strings_file.dart';
import 'package:fiber_app_lints/src/strings/location/strings_location.dart';
import 'package:fiber_app_lints/src/strings/sharing/repeated_string.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_key.dart';
import 'package:fiber_app_lints/src/strings/table/string_table.dart';
import 'package:fiber_app_lints/src/strings/usage/string_usages.dart';

/// The texts of an app: its CSV file at `lib/src/common/strings/strings.csv`,
/// and the Dart files that read them.
///
/// The rules of the texts and their quick fixes share it, so they agree on
/// what is unused or repeated, and write the CSV file and
/// `lib/gen/strings.g.dart` as `fiber strings` does.
///
/// ```dart
/// final strings = AppStrings.of(file);
/// strings?.unused; // the keys no file of lib/ reads
/// ```
final class AppStrings {
  /// The CSV file of the texts, from the package.
  static const String csvPath = StringsLocation.path;

  /// The generated getters, from the package.
  static const String generatedPath = 'lib/gen/strings.g.dart';

  /// The folder of the app.
  final Folder package;

  /// The text of the CSV file.
  final String csv;

  /// The table of [csv].
  final StringTable table;

  const AppStrings._({
    required this.package,
    required this.csv,
    required this.table,
  });

  /// The texts of the app of [file], or `null` when [file] is not in an app
  /// (no `lib/main.dart`), or when the CSV file is missing or has a mistake
  /// (`fiber strings` and `app_layout` say which).
  static AppStrings? of(File file) {
    final package = FeatureFolder.packageOf(file);
    if (package == null ||
        !_fileIn(package: package, path: 'lib/main.dart').exists) {
      return null;
    }
    final csvFile = _fileIn(package: package, path: csvPath);
    try {
      final csv = csvFile.readAsStringSync();
      return AppStrings._(
        package: package,
        csv: csv,
        table: StringTable.parse(csv),
      );
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// The CSV file.
  File get csvFile => fileAt(csvPath);

  /// The generated getters.
  File get generatedFile => fileAt(generatedPath);

  /// The file at [path], `/` between its folders, from the package.
  File fileAt(String path) => _fileIn(package: package, path: path);

  /// The keys of [table] that no Dart file of `lib/` reads, as
  /// `fiber strings unused` finds them.
  List<StringKey> get unused {
    final usages = StringUsages();
    for (final file in dartFiles(const <String>['lib'])) {
      usages.addSource(file.readAsStringSync());
    }
    return usages.unusedIn(table);
  }

  /// The texts of [table] written on more than one row.
  List<RepeatedString> get repeated => RepeatedString.allIn(table);

  /// The Dart files of [folders] of the package, written by hand, the
  /// generated getters left out; a folder that cannot be read counts as
  /// empty.
  List<File> dartFiles(List<String> folders) {
    final generated = generatedFile.path;
    final files = <File>[];
    final seen = <String>{};
    void visit(Folder folder) {
      if (!seen.add(FeatureFolder.realPathOf(folder))) return;
      for (final child in FeatureFolder.childrenOf(folder)) {
        if (child is Folder) {
          visit(child);
        } else if (child is File &&
            child.path.endsWith('.dart') &&
            child.path != generated) {
          files.add(child);
        }
      }
    }

    for (final folder in folders) {
      final root = package.provider.getFolder(
        package.provider.pathContext.join(package.path, folder),
      );
      if (root.exists) {
        visit(root);
      }
    }
    return files;
  }

  /// The generated getters of [table], as `fiber strings` writes them.
  static String generatedFor(StringTable table) =>
      writeStrings(table: table, csvPath: csvPath);

  static File _fileIn({required Folder package, required String path}) =>
      package.provider.getFile(
        package.provider.pathContext.joinAll(<String>[
          package.path,
          ...path.split('/'),
        ]),
      );
}
