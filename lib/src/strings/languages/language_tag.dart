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

import 'package:fiber_app_lints/src/strings/languages/unsupported_language_tag.dart';
import 'package:fiber_app_lints/src/strings/naming/dart_identifier.dart';
import 'package:fiber_app_lints/src/strings/naming/words.dart';

/// A language of the strings, as a BCP 47 tag (`en`, `pt-BR`, `zh-Hant`).
///
/// A plain text cannot be given where a tag is expected: it goes through
/// [LanguageTag.parse] first, which guarantees the tag fits a Flutter
/// `Locale`.
///
/// ```dart
/// final tag = LanguageTag.parse('zh_hant_tw'); // zh-Hant-TW
/// tag.scriptCode; // Hant
/// tag.memberName; // zhHantTw
/// ```
extension type const LanguageTag._(String value) implements String {
  /// [name] as a BCP 47 tag: `pt_BR` gives `pt-BR`, `EN` gives `en` and
  /// `zh_hant` gives `zh-Hant`.
  ///
  /// Throws an [UnsupportedLanguageTag] when [name] is not a language a
  /// Flutter `Locale` can hold: a language of 2 or 3 letters, then
  /// optionally a script of 4 letters, then optionally a region of 2 letters
  /// or 3 digits (`en`, `pt-BR`, `zh-Hant-TW`, `es-419`). Variants and
  /// extensions (`sl-rozaj`, `en-x-test`) are refused.
  factory LanguageTag.parse(String name) {
    final subtags = name.trim().split(_subtagSeparator);
    final tag = [
      subtags.first.toLowerCase(),
      for (final subtag in subtags.skip(1)) _normalized(subtag),
    ].join('-');
    if (!_supportedTag.hasMatch(tag)) {
      throw UnsupportedLanguageTag(name);
    }
    return LanguageTag._(tag);
  }

  /// The language subtag, in lower case: `pt` for `pt-BR`.
  String get languageCode => _subtags.first;

  /// The script subtag, `Hant` for `zh-Hant-TW`, or `null` when this tag
  /// has none.
  String? get scriptCode => _subtags
      .skip(1)
      .where((subtag) => subtag.length == _scriptLength)
      .firstOrNull;

  /// The region subtag, `BR` for `pt-BR` or `419` for `es-419`, or `null`
  /// when this tag has none.
  String? get countryCode => _subtags
      .skip(1)
      .where((subtag) => subtag.length != _scriptLength)
      .firstOrNull;

  /// The name of this language in the generated enum `Language`, in
  /// lowerCamelCase (`pt-BR` gives `ptBr`), with `language` in front when
  /// the tag alone cannot name an enum value (`is` gives `languageIs`).
  ///
  /// Two tags with the same member name would be two enum values of the same
  /// name, which is why a CSV header refuses them.
  String get memberName {
    final name = lowerCamelCase(value);
    if (isDartIdentifier(name) && !_membersOfLanguage.contains(name)) {
      return name;
    }
    return 'language${upperCamelCase(value)}';
  }

  List<String> get _subtags => value.split('-');

  /// [subtag] written as BCP 47 writes its kind of subtag: a region in
  /// capitals (`BR`), a script with a capital first (`Hant`), anything else
  /// as it is.
  static String _normalized(String subtag) => switch (subtag.length) {
    _regionLength => subtag.toUpperCase(),
    _scriptLength =>
      subtag[0].toUpperCase() + subtag.substring(1).toLowerCase(),
    _ => subtag,
  };
}

/// The length of a script subtag (`Hant`).
const int _scriptLength = 4;

/// The length of a region subtag written in letters (`BR`).
const int _regionLength = 2;

/// The characters that separate the subtags of a language name: `-` and
/// `_`.
final RegExp _subtagSeparator = RegExp('[-_]');

/// A tag a Flutter `Locale` can hold, once normalized: a language, an
/// optional script and an optional region.
final RegExp _supportedTag = RegExp(
  r'^[a-z]{2,3}(-[A-Z][a-z]{3})?(-([A-Z]{2}|[0-9]{3}))?$',
);

/// The members every enum already has, and the fields of the generated
/// enum `Language`, which cannot name one of its values.
const Set<String> _membersOfLanguage = {
  'index',
  'name',
  'values',
  'tag',
  'locale',
};
