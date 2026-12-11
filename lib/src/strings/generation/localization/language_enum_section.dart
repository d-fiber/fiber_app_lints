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

import 'package:fiber_app_lints/src/strings/generation/format_library.dart';
import 'package:fiber_app_lints/src/strings/generation/generated_section.dart';
import 'package:fiber_app_lints/src/strings/generation/literals/dart_literal.dart';
import 'package:fiber_app_lints/src/strings/generation/literals/locale_literal.dart';
import 'package:fiber_app_lints/src/strings/languages/language_tag.dart';

/// The enum `Language` of the generated file: one value per language
/// column, each with its BCP 47 tag and its `Locale`.
///
/// ```dart
/// enum Language {
///   en('en', Locale.fromSubtags(languageCode: 'en')),
///   ptBr('pt-BR', Locale.fromSubtags(languageCode: 'pt', countryCode: 'BR'));
///   ...
/// }
/// ```
final class LanguageEnumSection implements GeneratedSection {
  /// The languages of the table, in the order of its columns.
  final List<LanguageTag> languages;

  /// The library of `TaggedLanguage`, which the enum implements unless it
  /// is [FormatLibrary.none].
  final FormatLibrary format;

  /// The enum of [languages], in the order of the columns, implementing
  /// `TaggedLanguage` when the package sees [format].
  const LanguageEnumSection({required this.languages, required this.format});

  bool get _isImplementingTaggedLanguage => format != FormatLibrary.none;

  @override
  void writeTo(StringBuffer code) => code.write('''
/// A language of the strings, one per column of the CSV file.${_formatDoc()}
enum Language${_isImplementingTaggedLanguage ? ' implements TaggedLanguage' : ''} {
${languages.map(_valueOf).join(',\n')};

  const Language({required this.tag, required this.locale});

  /// Its BCP 47 tag (`en`, `pt-BR`).${_isImplementingTaggedLanguage ? '\n  @override' : ''}
  final String tag;

  /// Its locale, for `MaterialApp.locale`.
  final Locale locale;
}

''');

  /// The lines that tell the enum also picks the language of `Format`.
  String _formatDoc() => _isImplementingTaggedLanguage
      ? '\n///\n/// `Format.languageOf(Language.fr)` takes it too, to write dates,\n'
            '/// prices and units in that language.'
      : '';

  /// The value of [language] in the enum, with its tag and its locale.
  static String _valueOf(LanguageTag language) =>
      '  ${language.memberName}'
      '(tag: ${dartLiteral(language)}, locale: ${localeLiteral(language)})';
}
