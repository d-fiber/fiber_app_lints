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
import 'package:fiber_app_lints/src/strings/generation/groups/group_class_section.dart';
import 'package:fiber_app_lints/src/strings/table/string_group.dart';
import 'package:fiber_app_lints/src/strings/table/string_table.dart';

/// The class `StringsIn` of the generated file: the strings in one given
/// language, which `S.languageOf` gives, with one getter per group.
///
/// `S` gives its groups through static fields, which follow `S.current`.
/// Dart forbids an instance member named like a static one in the same
/// class, so the groups of one language live in this other class:
///
/// ```dart
/// S.home.title;                         // in S.current
/// S.languageOf(Language.fr).home.title; // in French
/// ```
///
/// Its only field is private, so no group can clash with a member of it.
final class StringsInSection implements GeneratedSection {
  /// The strings the class gives access to.
  final StringTable table;

  /// The class `StringsIn` of [table].
  const StringsInSection(this.table);

  @override
  void writeTo(StringBuffer code) => code.write('''
/// The strings in one language, whatever [S.current] is. Get it from
/// [S.languageOf].
final class StringsIn {
  final Language _language;

  const StringsIn._(this._language);

${table.groups.map(_getterOf).join('\n')}}

''');

  /// The getter of [group] in the language of the class. A group that is
  /// the same in every language is the static field of `S`.
  static String _getterOf(StringGroup group) {
    final type = GroupClassSection.classNameOf(group.name);
    final value = GroupClassSection.followsLanguage(group)
        ? '$type._(_language)'
        : 'S.${group.name}';
    return '  /// The strings of the group ${group.name}.\n'
        '  $type get ${group.name} => $value;\n';
  }
}
