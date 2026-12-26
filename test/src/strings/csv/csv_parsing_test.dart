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

import 'package:fiber_app_lints/strings.dart';
import 'package:test/test.dart';

import '../../../support/strings/refusals.dart';

void main() {
  test('keeps the ; and line breaks of a quoted cell', () {
    // Arrange
    const csv = 'a;"b;c\nd";"say ""hi"""\n';

    // Act
    final rows = parseCsv(csv);

    // Assert
    expect(rows, [
      ['a', 'b;c\nd', 'say "hi"'],
    ]);
  });

  test('keeps accents and characters outside of the basic plane', () {
    // Arrange
    const csv = 'café;"\u{1D11E} clef"\r\nnext;row';

    // Act
    final rows = parseCsv(csv);

    // Assert
    expect(rows, [
      ['café', '\u{1D11E} clef'],
      ['next', 'row'],
    ]);
  });

  test('gives each row its place in the text and its first line', () {
    // Arrange
    const csv = '\u{FEFF}a;"b\nc"\r\nd\re\n';

    // Act
    final rows = parseCsvRows(csv);

    // Assert
    expect(rows.map((row) => row.start).toList(), [1, 10, 12]);
    expect(rows.map((row) => row.end).toList(), [10, 12, 14]);
    expect(rows.map((row) => row.line).toList(), [1, 3, 4]);
  });

  test('refuses a quote never closed, naming the line it opens on', () {
    // Arrange
    const csv = 'a\nb;"open\nstill open';

    // Act
    List<List<String>> parse() => parseCsv(csv);

    // Assert
    expect(parse, throwsA(isRefusal<UnclosedQuote>(['Line 2', 'never closed'])));
  });

  test('refuses text after the closing quote of a cell', () {
    // Arrange
    const csv = 'a;"Hi" there\n';

    // Act
    List<List<String>> parse() => parseCsv(csv);

    // Assert
    expect(parse, throwsA(isRefusal<TextAfterClosingQuote>(['Line 1', 'Quote the whole'])));
  });
}
