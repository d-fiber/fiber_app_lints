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

import 'package:fiber_app_lints/src/strings/generation/literals/dart_literal.dart';
import 'package:fiber_app_lints/src/strings/languages/language_tag.dart';
import 'package:fiber_app_lints/src/strings/table/translated_string.dart';

/// The getter of one string in the class of its group, documented with its
/// fallback text.
///
/// A string whose texts write variables is a method instead: one variable
/// gives one positional parameter (`String title(int tasks)`), two or more
/// give named and required ones, in the order they first appear in the
/// fallback (`String summary({required int tasks, required String owner})`).
///
/// A string translated the same way in every language returns its text
/// ([SameTextGetter]); any other switches on the language its group holds,
/// else `S.current` ([LanguageSwitchGetter]). Either way, a language without its own
/// translation gets the fallback of the string.
sealed class StringGetter {
  /// The string the getter returns.
  final TranslatedString string;

  const StringGetter._(this.string);

  /// The getter of [string], whose texts follow [languages].
  factory StringGetter.of({required TranslatedString string, required List<LanguageTag> languages}) {
    final fallback = string.fallback;
    final translations = {
      for (var index = 0; index < languages.length; index++)
        if (string.texts[index] case final text when text.isNotEmpty && text != fallback) languages[index]: text,
    };
    return translations.isEmpty
        ? SameTextGetter(string)
        : LanguageSwitchGetter(string: string, translations: translations);
  }

  /// The expression the getter returns, in Dart.
  String get expression;

  /// What follows `String` in the declaration: `get next` for a getter,
  /// `title(int tasks)` for a method of one variable, and
  /// `summary({required int tasks, required String owner})` for one of
  /// more.
  String get signature {
    final variables = string.variables;
    if (variables.isEmpty) return 'get ${string.id}';
    if (variables.length == 1) return '${string.id}(${variables.single.parameter})';
    return '${string.id}({${variables.map((variable) => 'required ${variable.parameter}').join(', ')}})';
  }

  /// Writes the getter, its comment and a blank line at the end of [code].
  void writeTo(StringBuffer code) => code
    ..writeln('  /// ${string.fallback.replaceAll(_whiteSpaceRun, ' ').trim()}')
    ..writeln('  String $signature => $expression;')
    ..writeln();
}

/// The getter of a string that has one text for every language:
/// `String get next => 'Next';`.
final class SameTextGetter extends StringGetter {
  /// The getter of [string].
  const SameTextGetter(TranslatedString string) : super._(string);

  @override
  String get expression => dartTemplateLiteral(string.fallback);
}

/// The getter of a string whose text depends on the language:
///
/// ```dart
/// String get next => switch (_language ?? S.current) {
///   Language.fr => 'Suivant',
///   _ => 'Next',
/// };
/// ```
final class LanguageSwitchGetter extends StringGetter {
  /// The text of each language that has one other than the fallback, in the
  /// order of the columns.
  final Map<LanguageTag, String> translations;

  /// The getter of [string], with [translations] that differ from its
  /// fallback.
  const LanguageSwitchGetter({required TranslatedString string, required this.translations}) : super._(string);

  @override
  String get expression {
    final cases = [
      for (final MapEntry(key: language, value: text) in translations.entries)
        'Language.${language.memberName} => ${dartTemplateLiteral(text)}',
    ];
    return 'switch (_language ?? S.current) { ${cases.join(', ')}, '
        '_ => ${dartTemplateLiteral(string.fallback)} }';
  }
}

/// A run of white space, line breaks included, folded into one space in
/// the comment of a getter.
final RegExp _whiteSpaceRun = RegExp(r'\s+');
