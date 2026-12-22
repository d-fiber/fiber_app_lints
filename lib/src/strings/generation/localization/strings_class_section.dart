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
import 'package:fiber_app_lints/src/strings/generation/groups/group_class_section.dart';
import 'package:fiber_app_lints/src/strings/table/string_group.dart';
import 'package:fiber_app_lints/src/strings/table/string_table.dart';

/// The class `S` of the generated file: one static field per group, the
/// language the getters answer in, how it is chosen, and the strings of
/// one given language.
///
/// `S.current` is, in this order, the language the app resolved through
/// `S.delegate`, the first language of the phone the table has, and the
/// first column. A locale finds the closest column
/// of its language: the same script counts more than the same region, and
/// a column without script or region fits any.
final class StringsClassSection implements GeneratedSection {
  /// The strings the class gives access to.
  final StringTable table;

  /// The library the generated file imports `BaseStringsDelegate` from,
  /// which tells how the app gives `S.delegate` its language.
  final FormatLibrary format;

  /// The class `S` of [table], given to the app through `App` when
  /// [format] is `fiber_app`.
  const StringsClassSection({required this.table, required this.format});

  @override
  void writeTo(StringBuffer code) => code.write('''
/// The strings of the app, in the language of the app when [S.delegate] is
/// in its `localizationsDelegates`, else in the language of the phone.
///
/// ```dart
/// Text(S.common.next)
/// ```
final class S {
  const S._();

  /// The languages of the strings. The first one is used when no other
  /// fits.
  static const List<Language> languages = Language.values;

${_delegateDoc()}
  static const StringsDelegate delegate = StringsDelegate._();

  static Language? _fromApp;

  /// The language the strings are shown in: the one of the app, given by
  /// [delegate]. Before the delegate loads, or in an app without it, the
  /// first language of the phone the strings have, else
  /// [Language.${table.languages.first.memberName}].
${_currentDoc()}
  static Language get current => _fromApp ?? _phoneLanguage();

  /// The strings, for a widget that must rebuild when the language of the
  /// app changes: [context] depends on it. Needs [delegate] in the app.
  static S of(BuildContext context) =>
      Localizations.of<S>(context, S) ?? const S._();

  /// The strings in [language], whatever [current] is: for a text that
  /// must not follow the app, such as a notification in the language of
  /// its receiver.
  ///
  /// ```dart
  /// S.languageOf(Language.${table.languages.last.memberName}).${_exampleKey()}
  /// ```
  static StringsIn languageOf(Language language) => StringsIn._(language);

${table.groups.map(_fieldOf).join('\n')}
  /// The language of the strings closest to [locale], `null` when none
  /// has its language code. The same script counts more than the same
  /// region, and a column without script or region fits any: `zh-Hant-TW`
  /// picks `zh-Hant` before `zh-Hans`, `pt-PT` picks `pt` before `pt-BR`.
  /// On a tie, the first column wins.
  static Language? _closestTo(Locale locale) {
    Language? best;
    var bestScore = 0;
    for (final language in languages) {
      final candidate = language.locale;
      if (candidate.languageCode != locale.languageCode) {
        continue;
      }
      final score =
          1 +
          _subtagScore(
            candidate: candidate.scriptCode,
            wanted: locale.scriptCode,
            weight: 4,
          ) +
          _subtagScore(
            candidate: candidate.countryCode,
            wanted: locale.countryCode,
            weight: 2,
          );
      if (score > bestScore) {
        best = language;
        bestScore = score;
      }
    }
    return best;
  }

  /// How well the subtag [candidate] of a column fits the subtag [wanted]
  /// of a locale: [weight] when equal, half of it when the column has none,
  /// else nothing.
  static int _subtagScore({
    required String? candidate,
    required String? wanted,
    required int weight,
  }) {
    if (candidate == wanted) {
      return weight;
    }
    return candidate == null ? weight ~/ 2 : 0;
  }

  static List<Locale>? _phoneLocales;
  static Language _phoneChoice = languages.first;

  static Language _phoneLanguage() {
    final locales = PlatformDispatcher.instance.locales;
    if (!identical(locales, _phoneLocales)) {
      _phoneChoice = _languageOfPhone(locales);
      _phoneLocales = locales;
    }
    return _phoneChoice;
  }

  static Language _languageOfPhone(List<Locale> locales) {
    for (final locale in locales) {
      if (_closestTo(locale) case final language?) {
        return language;
      }
    }
    return languages.first;
  }
}

''');

  /// The static field of `S` that gives the strings of [group], in
  /// `S.current`.
  static String _fieldOf(StringGroup group) {
    final type = GroupClassSection.classNameOf(group.name);
    final argument = GroupClassSection.followsLanguage(group) ? 'null' : '';
    return '  /// The strings of the group ${group.name}.\n'
        '  static const $type ${group.name} = $type._($argument);\n';
  }

  /// The first key of the table, as a chain after `S.`: `common.next`,
  /// also for a table without strings.
  String _exampleKey() {
    final group = table.groups.firstOrNull;
    if (group == null) return 'common.next';
    return '${group.name}.${group.strings.first.id}';
  }

  bool get _isFiberApp => format != FormatLibrary.none;

  /// The doc of `S.delegate`: how the app gives it its language.
  String _delegateDoc() => _isFiberApp
      ? '''
  /// Gives the language of the app to the strings: `App` shows the
  /// language of the device among them, and builds every widget again when
  /// it changes, so that the strings read with no context follow it.
  ///
  /// ```dart
  /// App(router: router(), title: () => S.app.title, theme: const Theme(), strings: S.delegate);
  /// ```'''
      : '''
  /// Gives the language of the app to the strings, and rebuilds the
  /// widgets that call [S.of] when it changes. The `MaterialApp` and the
  /// `GlobalMaterialLocalizations` are those of `package:material_ui`.
  ///
  /// ```dart
  /// MaterialApp(
  ///   localizationsDelegates: [
  ///     S.delegate,
  ///     ...GlobalMaterialLocalizations.delegates,
  ///   ],
  ///   supportedLocales: S.delegate.supportedLocales,
  /// )
  /// ```''';

  /// The end of the doc of `S.current`: how the app shows another language.
  String _currentDoc() => _isFiberApp
      ? '''
  ///
  /// `App` follows the language of the device.'''
      : '''
  ///
  /// To show another language, give its locale to `MaterialApp.locale`.''';
}
