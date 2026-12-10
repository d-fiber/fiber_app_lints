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

/// The words of a Dart name, split where its case changes, for the rules
/// of the theme that read what a name says.
///
/// ```dart
/// NameWords.of('iOSTarget'); // [i, OS, Target]
/// NameWords.find(name: 'iOSTarget', words: NameWords.platforms); // ios
/// ```
final class NameWords {
  const NameWords._();

  /// The systems an app runs on, as a word of a name.
  static const List<String> platforms = <String>['android', 'ios', 'macos', 'windows', 'linux', 'web', 'fuchsia'];

  /// The families of devices of `fiber create`, as a word of a name.
  static const List<String> families = <String>['mobile', 'desktop', 'web'];

  static final RegExp _word = RegExp('[A-Z]+(?![a-z])|[A-Z]?[a-z]+|[0-9]+');

  /// The words of [name], as written: `pageTopPadding` gives `page`,
  /// `Top`, `Padding`.
  static List<String> of(String name) => <String>[for (final match in _word.allMatches(name)) match[0] ?? ''];

  /// The first of [words] that [name] holds, one word of it or two written
  /// together (`mac` and `OS` are `macos`), in lowercase, or `null`.
  static String? find({required String name, required List<String> words}) {
    final parts = <String>[for (final part in of(name)) part.toLowerCase()];
    for (var index = 0; index < parts.length; index++) {
      if (words.contains(parts[index])) return parts[index];
      final joined = index + 1 < parts.length ? '${parts[index]}${parts[index + 1]}' : '';
      if (words.contains(joined)) return joined;
    }
    return null;
  }
}
