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

import 'package:fiber_app_lints/src/strings/csv/rows/line_number.dart';

/// One row of a CSV file: its cells, and where it sits in the text, its line
/// break included, so that it can be removed without touching the rest.
final class CsvRow {
  /// The cells, unquoted, white space kept.
  final List<String> cells;

  /// The offset of the first character of this row in the text.
  final int start;

  /// The offset just after the line break of this row, or the length of the
  /// text for a last row without one.
  final int end;

  /// The line of the file this row starts on.
  final LineNumber line;

  /// The row of [cells], from the offset [start] to the offset [end] of the
  /// text, starting on [line].
  const CsvRow({
    required this.cells,
    required this.start,
    required this.end,
    required this.line,
  });

  /// Whether every cell is empty or white space: a blank line, or `;;;`.
  bool get isBlank => cells.every(_isBlankCell);

  /// The cells up to the last one that is not blank.
  ///
  /// Spreadsheets often export empty cells at the end of a row
  /// (`common;next;Next;;`); they carry nothing and are not counted.
  List<String> get filledCells {
    var length = cells.length;
    while (length > 0 && _isBlankCell(cells[length - 1])) {
      length--;
    }
    return cells.sublist(0, length);
  }
}

/// Whether [cell] is empty or white space.
bool _isBlankCell(String cell) => cell.trim().isEmpty;
