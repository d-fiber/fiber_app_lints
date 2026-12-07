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

import 'package:fiber_app_lints/src/strings/csv/reading/csv_reader.dart';
import 'package:fiber_app_lints/src/strings/csv/rows/csv_row.dart';

/// The rows of [csv], each as its list of cells.
///
/// Cells are split on `;`, with the quoting of the CSV format: a cell that
/// starts with a double quote may hold `;` and line breaks up to its closing
/// double quote, and a doubled double quote inside stands for one. A double
/// quote inside a cell that does not start with one is a plain character
/// (`5" screen`).
///
/// A row ends with `\n`, `\r\n` or a lone `\r`; a line break inside a quoted
/// cell is kept as `\n`. A byte order mark at the start is skipped. A final
/// empty line is not a row.
///
/// Throws an `UnclosedQuote` or a `TextAfterClosingQuote`, both a
/// [FormatException] naming the line, when the quoting is broken.
///
/// ```dart
/// parseCsv('a;"b;c"\nd;e'); // [[a, b;c], [d, e]]
/// ```
List<List<String>> parseCsv(String csv) => [
  for (final row in parseCsvRows(csv)) row.cells,
];

/// The rows of [csv] like [parseCsv], each with its place in the text, so
/// that `withoutRows` can remove some of them.
///
/// Throws like [parseCsv].
List<CsvRow> parseCsvRows(String csv) => CsvReader(csv).read();
