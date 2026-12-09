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

import 'package:dart_style/dart_style.dart';
import 'package:fiber_app_lints/src/strings/generation/file_header_section.dart';
import 'package:fiber_app_lints/src/strings/generation/format_library.dart';
import 'package:fiber_app_lints/src/strings/generation/generated_section.dart';
import 'package:fiber_app_lints/src/strings/generation/groups/group_class_section.dart';
import 'package:fiber_app_lints/src/strings/generation/groups/strings_in_section.dart';
import 'package:fiber_app_lints/src/strings/generation/localization/language_enum_section.dart';
import 'package:fiber_app_lints/src/strings/generation/localization/strings_class_section.dart';
import 'package:fiber_app_lints/src/strings/generation/localization/strings_delegate_section.dart';
import 'package:fiber_app_lints/src/strings/table/string_table.dart';

/// The formatted source of `lib/gen/app/strings.g.dart` for [table]: the enum
/// `Language`, the class `S` with one static field per group, its
/// `LocalizationsDelegate`, the class `StringsIn` of the strings in one
/// language, and one class per group with a getter per string.
///
/// [csvPath] names the CSV file in the header comment of the generated file.
/// When [format] is not [FormatLibrary.none], `Language` implements the
/// `TaggedLanguage` it imports, so `Format.languageOf(Language.fr)` takes it,
/// and the delegate ties `Format` and `Currency` to the language of the app.
/// The same table always gives the same source, so the generated file only
/// changes in a commit when the CSV file does.
///
/// ```dart
/// writeStrings(table: StringTable.parse(csv), csvPath: 'assets/strings.csv');
/// ```
String writeStrings({required StringTable table, required String csvPath, FormatLibrary format = FormatLibrary.none}) {
  final sections = <GeneratedSection>[
    FileHeaderSection(csvPath: csvPath, format: format),
    LanguageEnumSection(languages: table.languages, format: format),
    StringsClassSection(table: table, format: format),
    StringsDelegateSection(languages: table.languages, format: format),
    StringsInSection(table),
    for (final group in table.groups) GroupClassSection(group: group, languages: table.languages),
  ];
  final code = StringBuffer();
  for (final section in sections) {
    section.writeTo(code);
  }
  return DartFormatter(languageVersion: DartFormatter.latestLanguageVersion, pageWidth: 120).format(code.toString());
}
