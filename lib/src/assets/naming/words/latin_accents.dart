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

/// [text] with each Latin letter with an accent replaced by its plain
/// letters, and any other character beyond ASCII replaced by a space:
/// `crème brûlée` gives `creme brulee`, `Æsir` gives `AEsir`, `日本` gives
/// two spaces.
///
/// An accent stored apart from its letter, as macOS may write `crème` in
/// a file name, is dropped too, so a name gives the same getter on every
/// disk.
String withoutAccents(String text) {
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    if (_isCombiningAccent(rune)) continue;
    final character = String.fromCharCode(rune);
    buffer.write(rune < 0x80 ? character : (_plainLetters[character] ?? ' '));
  }
  return buffer.toString();
}

/// Whether [rune] is an accent written after its letter (`e` then `\u0300`
/// for `è`), from the block of combining diacritical marks.
bool _isCombiningAccent(int rune) => rune >= 0x0300 && rune <= 0x036F;

/// The plain letters of each Latin letter with an accent, built once from
/// [_accentedLetters].
final Map<String, String> _plainLetters = {
  for (final MapEntry(key: plain, value: accented) in _accentedLetters.entries)
    for (final rune in accented.runes) String.fromCharCode(rune): plain,
};

/// The Latin letters with an accent, by the plain letters that replace
/// them.
const Map<String, String> _accentedLetters = {
  'a': 'àáâãäåāăą',
  'A': 'ÀÁÂÃÄÅĀĂĄ',
  'ae': 'æ',
  'AE': 'Æ',
  'c': 'çćĉċč',
  'C': 'ÇĆĈĊČ',
  'd': 'ďđð',
  'D': 'ĎĐÐ',
  'e': 'èéêëēĕėęě',
  'E': 'ÈÉÊËĒĔĖĘĚ',
  'g': 'ĝğġģ',
  'G': 'ĜĞĠĢ',
  'h': 'ĥħ',
  'H': 'ĤĦ',
  'i': 'ìíîïĩīĭįı',
  'I': 'ÌÍÎÏĨĪĬĮİ',
  'j': 'ĵ',
  'J': 'Ĵ',
  'k': 'ķ',
  'K': 'Ķ',
  'l': 'ĺļľŀł',
  'L': 'ĹĻĽĿŁ',
  'n': 'ñńņňŉ',
  'N': 'ÑŃŅŇ',
  'o': 'òóôõöøōŏő',
  'O': 'ÒÓÔÕÖØŌŎŐ',
  'oe': 'œ',
  'OE': 'Œ',
  'r': 'ŕŗř',
  'R': 'ŔŖŘ',
  's': 'śŝşš',
  'S': 'ŚŜŞŠ',
  'ss': 'ß',
  't': 'ţťŧ',
  'T': 'ŢŤŦ',
  'th': 'þ',
  'TH': 'Þ',
  'u': 'ùúûüũūŭůűų',
  'U': 'ÙÚÛÜŨŪŬŮŰŲ',
  'w': 'ŵ',
  'W': 'Ŵ',
  'y': 'ýÿŷ',
  'Y': 'ÝŸŶ',
  'z': 'źżž',
  'Z': 'ŹŻŽ',
};
