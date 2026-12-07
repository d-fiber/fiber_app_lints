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

import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

/// The quick fix of `no_comment_in_app`: removes the comment, with its
/// lines when it stands alone on them, or the spaces before it when it
/// ends a line of code.
final class RemoveComment extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.removeComment',
    DartFixKindPriority.standard,
    'Remove the comment',
  );

  /// The fix for the diagnostic of [context].
  RemoveComment({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.automatically;

  @override
  FixKind get fixKind => kind;

  @override
  FixKind get multiFixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final offset = diagnosticOffset ?? selectionOffset;
    final length = diagnosticLength ?? selectionLength;
    if (length == 0) return;
    final range = _rangeOf(
      content: unitResult.content,
      start: offset,
      end: offset + length,
    );
    await builder.addDartFileEdit(file, (builder) {
      builder.addDeletion(range);
    });
  }

  /// What to delete for the comment from [start] to [end] of [content]:
  /// its lines when it stands alone on them, else the comment with the
  /// spaces before it, or after it when none is before, so that the code
  /// around keeps one space at most.
  static SourceRange _rangeOf({
    required String content,
    required int start,
    required int end,
  }) {
    final lineStart = start == 0 ? 0 : content.lastIndexOf('\n', start - 1) + 1;
    final newline = content.indexOf('\n', end);
    final lineEnd = newline == -1 ? content.length : newline;
    final before = content.substring(lineStart, start);
    final after = content.substring(end, lineEnd);
    if (before.trim().isEmpty && after.trim().isEmpty) {
      final deleteEnd = newline == -1 ? lineEnd : lineEnd + 1;
      return SourceRange(lineStart, deleteEnd - lineStart);
    }
    final spaceBefore = before.length - before.trimRight().length;
    if (spaceBefore > 0) {
      return SourceRange(start - spaceBefore, end - start + spaceBefore);
    }
    final spaceAfter = after.length - after.trimLeft().length;
    return SourceRange(start, end - start + spaceAfter);
  }
}
