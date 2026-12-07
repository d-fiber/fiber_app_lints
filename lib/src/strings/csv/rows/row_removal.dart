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

import 'package:fiber_app_lints/src/strings/csv/rows/csv_row.dart';

/// [csv] without [rows], every other character kept as it is: the quoting,
/// the blank lines and the line breaks of the rows that stay.
///
/// [rows] must come from parsing this same [csv] with `parseCsvRows`; they
/// may be given in any order.
///
/// ```dart
/// final rows = parseCsvRows('group;id;en\r\ncommon;next;Next\r\n');
/// withoutRows(csv: 'group;id;en\r\ncommon;next;Next\r\n', rows: [rows[1]]);
/// // 'group;id;en\r\n'
/// ```
String withoutRows({required String csv, required Iterable<CsvRow> rows}) {
  final removed = rows.toList()
    ..sort((first, second) => first.start.compareTo(second.start));
  final kept = StringBuffer();
  var from = 0;
  for (final row in removed) {
    kept.write(csv.substring(from, row.start));
    from = row.end;
  }
  kept.write(csv.substring(from));
  return kept.toString();
}
