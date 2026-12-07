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
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

/// The quick fix of `unused_constant`: removes the constant. A
/// declaration of one constant goes with its comments, its annotations and
/// the blank line it leaves; in a list such as `const int a = 1, b = 2;`,
/// only the constant and its comma go.
///
/// ```dart
/// const String supportEmail = 'help@fiber.dev'; // removed, line and all
/// ```
final class RemoveUnusedConstant extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.removeUnusedConstant',
    DartFixKindPriority.standard,
    "Remove '{0}'",
  );
  String _name = '';

  /// The fix for the diagnostic of [context].
  RemoveUnusedConstant({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  List<String> get fixArguments => <String>[_name];

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final variable = node.thisOrAncestorOfType<VariableDeclaration>();
    final list = variable?.parent;
    final declaration = list?.parent;
    if (variable == null ||
        list is! VariableDeclarationList ||
        declaration is! TopLevelVariableDeclaration) {
      return;
    }
    _name = variable.name.lexeme;
    final variables = list.variables;
    final index = variables.indexOf(variable);
    final SourceRange range;
    if (variables.length > 1) {
      range = index < variables.length - 1
          ? SourceRange(
              variable.offset,
              variables[index + 1].offset - variable.offset,
            )
          : SourceRange(
              variables[index - 1].end,
              variable.end - variables[index - 1].end,
            );
    } else {
      range = _linesOf(
        content: unitResult.content,
        start: declaration.offset,
        end: declaration.end,
      );
    }
    await builder.addDartFileEdit(file, (builder) {
      builder.addDeletion(range);
    });
  }

  /// What to delete for the code from [start] to [end] of [content]: its
  /// lines when it stands alone on them, and one of the blank lines around
  /// it when it sits between two, so that one blank line is left.
  static SourceRange _linesOf({
    required String content,
    required int start,
    required int end,
  }) {
    final lineStart = _lineStartOf(content: content, offset: start);
    final lineEnd = _lineEndOf(content: content, offset: end);
    if (content.substring(lineStart, start).trim().isNotEmpty ||
        content.substring(end, lineEnd).trim().isNotEmpty) {
      return SourceRange(start, end - start);
    }
    var from = lineStart;
    var to = lineEnd;
    final blankBefore =
        lineStart > 0 &&
        content
            .substring(
              _lineStartOf(content: content, offset: lineStart - 1),
              lineStart,
            )
            .trim()
            .isEmpty;
    final nextEnd = _lineEndOf(content: content, offset: lineEnd);
    final blankAfter =
        lineEnd < content.length &&
        content.substring(lineEnd, nextEnd).trim().isEmpty;
    if (blankAfter && (blankBefore || lineStart == 0)) {
      to = nextEnd;
    } else if (blankBefore && lineEnd == content.length) {
      from = _lineStartOf(content: content, offset: lineStart - 1);
    }
    return SourceRange(from, to - from);
  }

  /// The start of the line of [offset] in [content].
  static int _lineStartOf({required String content, required int offset}) =>
      offset == 0 ? 0 : content.lastIndexOf('\n', offset - 1) + 1;

  /// The end of the line of [offset] in [content], its line break included.
  static int _lineEndOf({required String content, required int offset}) {
    final newline = content.indexOf('\n', offset);
    return newline == -1 ? content.length : newline + 1;
  }
}
