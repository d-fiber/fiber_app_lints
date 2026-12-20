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

/// The `name` of a `@NavigatorView`: written in snake_case, it becomes a
/// member of `context.navigator` in lowerCamelCase, and a segment of the
/// path in kebab-case.
///
/// ```dart
/// const ViewName('cart_review').member;      // cartReview
/// const ViewName('cartReview').snakeCase;   // cart_review
/// ViewName.ofView('CartReviewView').text;    // cart_review
/// ```
extension type const ViewName(String text) {
  /// The names the build accepts: lowercase letters and digits, in words
  /// joined by one underscore, starting with a letter.
  static final RegExp format = RegExp(r'^[a-z][a-z0-9]*(?:_[a-z0-9]+)*$');

  /// The name a view of the class [className] gets: `cart_review` for
  /// `CartReviewView`.
  factory ViewName.ofView(String className) => ViewName(ViewName(className.replaceFirst(_viewSuffix, '')).snakeCase);

  /// Whether the name is written in snake_case, starting with a letter.
  bool get isSnakeCase => format.hasMatch(text);

  /// The name in snake_case: `cartReview` and `CartReview` give
  /// `cart_review`.
  String get snakeCase => _words.join('_');

  /// The member of `context.navigator` that opens the view: `cart_review`
  /// gives `cartReview`.
  String get member {
    final words = _words;
    if (words.isEmpty) return '';
    return words.first + words.skip(1).map((word) => word[0].toUpperCase() + word.substring(1)).join();
  }

  /// Whether [member] is a reserved word of Dart, which no member can be
  /// named.
  bool get isReservedWord => _reservedWords.contains(member);

  /// The words of the name, in lowercase, cut on every character that is
  /// neither a letter nor a digit and on the capitals of camelCase.
  List<String> get _words => text
      .replaceAllMapped(_camelHump, (match) => '${match[1]}_${match[2]}')
      .split(_separators)
      .where((word) => word.isNotEmpty)
      .map((word) => word.toLowerCase())
      .toList();
}

/// The `View` that ends the name of a view class.
final RegExp _viewSuffix = RegExp(r'View$');

/// A lowercase letter or a digit followed by a capital, where camelCase
/// starts a new word.
final RegExp _camelHump = RegExp('([a-z0-9])([A-Z])');

/// The characters that separate two words: anything but a letter or a
/// digit.
final RegExp _separators = RegExp('[^A-Za-z0-9]+');

/// The reserved words of Dart, which cannot name a member.
const List<String> _reservedWords = <String>[
  'assert',
  'break',
  'case',
  'catch',
  'class',
  'const',
  'continue',
  'default',
  'do',
  'else',
  'enum',
  'extends',
  'false',
  'final',
  'finally',
  'for',
  'if',
  'in',
  'is',
  'new',
  'null',
  'rethrow',
  'return',
  'super',
  'switch',
  'this',
  'throw',
  'true',
  'try',
  'var',
  'void',
  'while',
  'with',
];
