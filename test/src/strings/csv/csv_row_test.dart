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

void main() {
  CsvRow rowOf(List<String> cells) => CsvRow(cells: cells, start: 0, end: 0, line: LineNumber.first);

  test('a row of empty or white space cells is blank', () {
    // Arrange
    final rows = [
      rowOf(['']),
      rowOf(['', ' ', '\t']),
      rowOf(['', 'x']),
    ];

    // Act
    final blanks = rows.map((row) => row.isBlank).toList();

    // Assert
    expect(blanks, [true, true, false]);
  });

  test('the filled cells stop at the last one that is not blank', () {
    // Arrange
    final row = rowOf(['common', '', 'Next', ' ', '']);

    // Act
    final cells = row.filledCells;

    // Assert
    expect(cells, ['common', '', 'Next']);
  });
}
