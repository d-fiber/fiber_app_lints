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

import 'package:fiber_app_lints/src/strings/generation/generated_section.dart';
import 'package:fiber_app_lints/src/strings/generation/groups/string_getter.dart';
import 'package:fiber_app_lints/src/strings/languages/language_tag.dart';
import 'package:fiber_app_lints/src/strings/naming/words.dart';
import 'package:fiber_app_lints/src/strings/table/keys/group_name.dart';
import 'package:fiber_app_lints/src/strings/table/string_group.dart';

/// The private class of one group in the generated file, with one getter
/// per string, which `S` gives through a static field (`S.common`) and
/// `StringsIn` through a getter (`S.languageOf(Language.fr).common`).
///
/// A group whose texts depend on the language holds the language it reads,
/// `null` for `S.current`. A group with one text per string for every
/// language holds none, and is the same in every language.
final class GroupClassSection implements GeneratedSection {
  /// The group the class holds the getters of.
  final StringGroup group;

  /// The languages of the table, in the order of its columns.
  final List<LanguageTag> languages;

  /// The class of [group], whose texts follow [languages].
  const GroupClassSection({required this.group, required this.languages});

  /// The private name of the class of [group]: `_Common` for `common`.
  static String classNameOf(GroupName group) => '_${upperCamelCase(group)}';

  /// Whether a text of [group] depends on the language, so that its class
  /// holds the language it reads.
  static bool followsLanguage(StringGroup group) => group.strings.any(
    (string) =>
        string.texts.any((text) => text.isNotEmpty && text != string.fallback),
  );

  @override
  void writeTo(StringBuffer code) {
    final className = classNameOf(group.name);
    code
      ..writeln('/// The strings of the group ${group.name}.')
      ..writeln('final class $className {');
    if (followsLanguage(group)) {
      code
        ..writeln('  final Language? _language;')
        ..writeln()
        ..writeln('  const $className._(this._language);');
    } else {
      code.writeln('  const $className._();');
    }
    code.writeln();
    for (final string in group.strings) {
      StringGetter.of(string: string, languages: languages).writeTo(code);
    }
    code
      ..writeln('}')
      ..writeln();
  }
}
