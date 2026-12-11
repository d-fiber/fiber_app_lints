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
import 'package:fiber_app_lints/src/strings/generation/literals/locale_literal.dart';
import 'package:fiber_app_lints/src/strings/languages/language_tag.dart';

/// The class `StringsDelegate` of the generated file: the
/// `LocalizationsDelegate` that tells `S` the language Flutter resolved for
/// the app, and lists the locales of the languages.
///
/// When the package sees `format`, the delegate is the
/// `FiberStringsDelegate` that `FiberApp(strings: S.delegate)` takes, so
/// the app gives its strings in one value. It also ties `Format` to that
/// language, and `Currency.current` to the region of the phone and that
/// language, so the app sets up neither in `main`. The region is read from
/// `PlatformDispatcher.instance`, which exists before the binding of
/// Flutter, so a test that loads the delegate on its own still works.
///
/// ```dart
/// StringsDelegateSection(languages: table.languages, format: .fiberApp);
/// ```
final class StringsDelegateSection implements GeneratedSection {
  /// The languages of the table, in the order of its columns.
  final List<LanguageTag> languages;

  /// The library of `Format` and `Currency`, which the delegate ties to the
  /// language of the app unless it is [FormatLibrary.none].
  final FormatLibrary format;

  /// The delegate of [languages], tying `Format` and `Currency` to the
  /// language of the app when the package sees [format].
  const StringsDelegateSection({required this.languages, required this.format});

  bool get _isFollowingFormat => format != FormatLibrary.none;

  @override
  void writeTo(StringBuffer code) => code.write('''
${_usageDoc()}${_formatDoc()}
final class StringsDelegate extends ${_isFollowingFormat ? 'FiberStringsDelegate<S>' : 'LocalizationsDelegate<S>'} {
  const StringsDelegate._();

  /// One locale per language of the strings, the first one first.${_isFollowingFormat ? '\n  @override' : ''}
  List<Locale> get supportedLocales => const [${languages.map(localeLiteral).join(', ')}];

  @override
  bool isSupported(Locale locale) => S._closestTo(locale) != null;

  @override
  Future<S> load(Locale locale) {
    S._fromApp = S._closestTo(locale);${_formatCalls()}
    return SynchronousFuture(const S._());
  }

  @override
  bool shouldReload(StringsDelegate old) => false;${_formatSources()}
}

''');

  /// How the app gives the delegate its language: through `FiberApp` when
  /// the package depends on `fiber_app`, else through the root widget.
  String _usageDoc() => _isFollowingFormat
      ? '/// Gives the language of the app to [S]: give it to `FiberApp`, which\n'
            '/// shows the language of the device among [supportedLocales] and follows\n'
            '/// it when it changes:\n'
            '///\n'
            '/// ```dart\n'
            '/// FiberApp(router: router(), title: () => S.app.title, strings: S.delegate);\n'
            '/// ```'
      : '/// Gives the language of the app to [S]: put [S.delegate] in the\n'
            '/// `localizationsDelegates` of the app, and [supportedLocales] in its\n'
            '/// `supportedLocales`.';

  /// The lines that tell the delegate also sets `Format` and `Currency`.
  String _formatDoc() => _isFollowingFormat
      ? '\n///\n/// It also makes `Format` write in that language, and '
            '`Currency.current`\n/// follow the region of the phone and that '
            'language, each time Flutter\n/// resolves the language of the app.'
      : '';

  /// The calls that tie `Format` and `Currency` to the language of the app.
  String _formatCalls() => _isFollowingFormat
      ? '\n    Format.set(_currentTag);'
            '\n    Currency.useLocale(region: _phoneRegion, language: _currentTag);'
      : '';

  /// The functions `Format` and `Currency` read at each call.
  String _formatSources() => _isFollowingFormat
      ? '''


  static String _currentTag() => S.current.tag;

  static String? _phoneRegion() =>
      PlatformDispatcher.instance.locale.countryCode;'''
      : '';
}
