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

/// A CSV text whose quoting is broken, so that its cells cannot be told
/// apart.
///
/// Reading on would swallow the rest of the file into one cell, or cut a
/// text in two, so the reader stops at the [line] where the quoting breaks.
/// It is a [FormatException], whose message names that line.
sealed class CsvSyntaxException extends FormatException {
  /// The line where the quoting breaks.
  final LineNumber line;

  CsvSyntaxException({required this.line, required String reason})
    : super('Line $line: $reason');
}

/// A cell that opens a double quote and never closes it.
///
/// The [line] is the one the quote opens on, which is where the mistake
/// usually is, not the end of the file the reader reached.
final class UnclosedQuote extends CsvSyntaxException {
  /// The refusal of a quote opened on [line].
  UnclosedQuote(LineNumber line)
    : super(
        line: line,
        reason: 'a cell opens a double quote that is never closed.',
      );
}

/// A quoted cell followed by more text before the next `;` or line break,
/// such as `"Hi" there`.
final class TextAfterClosingQuote extends CsvSyntaxException {
  /// The refusal of a quoted cell closed on [line].
  TextAfterClosingQuote(LineNumber line)
    : super(
        line: line,
        reason:
            'text follows the closing double quote of a cell. Quote the whole '
            'cell, and double each quote inside it.',
      );
}
