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

import 'package:analyzer/source/source_range.dart';

/// What to delete for the code from [start] to [end] of [content]: its
/// lines when it stands alone on them, and one of the blank lines around
/// it when it sits between two, so that one blank line is left. The blank
/// line above the last member of a class goes with it, so no blank line
/// is left before the closing `}`. A comment at the end of its last line
/// goes with it.
///
/// ```dart
/// removedLines(content: 'a;\n\nb;\n\nc;\n', start: 4, end: 6); // 'b;\n\n'
/// ```
SourceRange removedLines({required String content, required int start, required int end}) {
  final lineStart = _lineStartOf(content: content, offset: start);
  final lineEnd = _lineEndOf(content: content, offset: end);
  final tail = content.substring(end, lineEnd).trim();
  if (content.substring(lineStart, start).trim().isNotEmpty || (tail.isNotEmpty && !tail.startsWith('//'))) {
    return SourceRange(start, end - start);
  }
  var from = lineStart;
  var to = lineEnd;
  final isBlankBefore =
      lineStart > 0 &&
      content.substring(_lineStartOf(content: content, offset: lineStart - 1), lineStart).trim().isEmpty;
  final nextEnd = _lineEndOf(content: content, offset: lineEnd);
  final isBlankAfter = lineEnd < content.length && content.substring(lineEnd, nextEnd).trim().isEmpty;
  if (isBlankAfter && (isBlankBefore || lineStart == 0)) {
    to = nextEnd;
  } else if (isBlankBefore &&
      (lineEnd == content.length || content.substring(lineEnd, nextEnd).trim().startsWith('}'))) {
    from = _lineStartOf(content: content, offset: lineStart - 1);
  }
  return SourceRange(from, to - from);
}

/// The start of the line of [offset] in [content].
int _lineStartOf({required String content, required int offset}) =>
    offset == 0 ? 0 : content.lastIndexOf('\n', offset - 1) + 1;

/// The end of the line of [offset] in [content], its line break included.
int _lineEndOf({required String content, required int offset}) {
  final newline = content.indexOf('\n', offset);
  return newline == -1 ? content.length : newline + 1;
}
