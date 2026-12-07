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

import 'package:fiber_app_lints/src/assets/naming/words/latin_accents.dart';

/// The words of [text], split on every character that is neither a letter
/// nor a digit (`_`, `-`, spaces, `'`, `$`...) and on the capitals of
/// camelCase: `sign_in` and `signIn` both give `[sign, in]`.
///
/// Latin letters with an accent lose it first (`café` gives `[cafe]`);
/// other characters, such as CJK or emoji, separate words like `_`.
List<String> wordsOf(String text) =>
    withoutAccents(text)
        .replaceAllMapped(_camelHump, (match) => '${match[1]}_${match[2]}')
        .split(_separators)
        .where((word) => word.isNotEmpty)
        .map((word) => word.toLowerCase())
        .toList();

/// [text] as a lowerCamelCase name: `sign_in` gives `signIn`.
String camelCase(String text) {
  final words = wordsOf(text);
  if (words.isEmpty) return '';
  return words.first + words.skip(1).map(capitalized).join();
}

/// [text] as an UpperCamelCase name: `sign_in` gives `SignIn`.
String pascalCase(String text) => wordsOf(text).map(capitalized).join();

/// [word] with its first letter in capital: `logo` gives `Logo`.
String capitalized(String word) =>
    word.isEmpty ? word : word[0].toUpperCase() + word.substring(1);

/// A lower case letter or a digit followed by a capital, where camelCase
/// starts a new word.
final RegExp _camelHump = RegExp('([a-z0-9])([A-Z])');

/// The characters that separate two words: anything but a letter or a
/// digit.
final RegExp _separators = RegExp('[^A-Za-z0-9]+');
