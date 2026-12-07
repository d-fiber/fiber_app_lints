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
import 'package:fiber_app_lints/src/rules/feature/constants_at_top.dart';

/// The quick fix of `constants_at_top`: moves every constant of the file
/// that is too low right after the constants already at the top, or after
/// the imports, in the order they were written, with their comments and
/// annotations. A blank line separates each of them.
///
/// ```dart
/// import 'package:fiber_app/fiber_app.dart';
///
/// const double _gap = 8; // was below SettingsView
///
/// final class SettingsView extends StatelessWidget { ... }
/// ```
final class MoveConstantsToTop extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.moveConstantsToTop',
    DartFixKindPriority.standard,
    'Move the constants to the top of the file',
  );

  /// The fix for the diagnostic of [context].
  MoveConstantsToTop({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final unit = unitResult.unit;
    final content = unitResult.content;
    final misplaced = ConstantsAtTop.misplacedIn(unit);
    if (misplaced.isEmpty) return;
    final declarations = unit.declarations;
    final inPlace = declarations
        .takeWhile((declaration) => declaration is TopLevelVariableDeclaration)
        .lastOrNull;
    final anchor = inPlace?.end ?? unit.directives.lastOrNull?.end;
    final eol = defaultEol;
    final moved = <String>[];
    await builder.addDartFileEdit(file, (builder) {
      for (final declaration in misplaced) {
        final previous = declarations[declarations.indexOf(declaration) - 1];
        final start = _startAfter(
          content: content,
          end: previous.end,
          next: declaration.offset,
        );
        final end = _endOf(content: content, declaration: declaration);
        moved.add(content.substring(start, end).trim());
        builder.addDeletion(SourceRange(start, end - start));
      }
      final text = moved.join('$eol$eol');
      if (anchor == null) {
        builder.addSimpleInsertion(declarations.first.offset, '$text$eol$eol');
      } else {
        builder.addSimpleInsertion(anchor, '$eol$eol$text');
      }
    });
  }

  /// Where the text of the declaration at [next], after a node ending at
  /// [end], starts: the end of the line of that node, so that a comment
  /// closing that line stays with it.
  static int _startAfter({
    required String content,
    required int end,
    required int next,
  }) {
    final newline = content.indexOf('\n', end);
    if (newline == -1 || newline > next) return end;
    return newline > end && content[newline - 1] == '\r'
        ? newline - 1
        : newline;
  }

  /// The end of [declaration], a comment closing its line included.
  static int _endOf({
    required String content,
    required TopLevelVariableDeclaration declaration,
  }) {
    final newline = content.indexOf('\n', declaration.end);
    final lineEnd = newline == -1 ? content.length : newline;
    final rest = content.substring(declaration.end, lineEnd).trimRight();
    return rest.trimLeft().startsWith('//')
        ? declaration.end + rest.length
        : declaration.end;
  }
}
