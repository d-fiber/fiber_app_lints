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
import 'package:fiber_app_lints/src/rules/theme/theme_scale_order.dart';

/// The quick fix of `theme_scale_order`: sorts the steps of the scale from
/// the smallest to the largest, in the places the steps take. The values
/// that are not steps, such as `padding`, stay where they are.
///
/// ```dart
/// double get small => 12;   // double get tiny => 4;
/// double get tiny => 4;     // double get small => 12;
/// double get padding => 10; // double get padding => 10;
/// ```
///
/// Each step moves with its whole lines: the comments right above it, a
/// `// TODO` above its doc comment included, and the comment at the end of
/// its last line. A comment set apart from the step by a blank line, such
/// as the title of a section, stays in its place.
final class SortThemeScale extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind('fiber.fix.sortThemeScale', DartFixKindPriority.standard, 'Sort the scale');

  /// The fix for the diagnostic of [context].
  SortThemeScale({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final declaration = node.thisOrAncestorOfType<ClassDeclaration>();
    if (declaration == null) return;
    final steps = ThemeScaleOrder.stepsOf(declaration);
    final sorted = ThemeScaleOrder.sorted(steps);
    final content = unitResult.content;
    final ranges = <MethodDeclaration, SourceRange>{
      for (final step in steps) step: rangeOf(content: content, step: step),
    };
    await builder.addDartFileEdit(file, (builder) {
      for (var index = 0; index < steps.length; index++) {
        if (steps[index] == sorted[index]) continue;
        final place = ranges[steps[index]];
        final moved = ranges[sorted[index]];
        if (place == null || moved == null) continue;
        builder.addSimpleReplacement(place, content.substring(moved.offset, moved.end));
      }
    });
  }

  /// The lines of [step] in [content]: from the first line of the comments
  /// right above it, with no blank line between, to the end of its last
  /// line, the line break left out.
  static SourceRange rangeOf({required String content, required MethodDeclaration step}) {
    var start = _lineStartOf(content: content, offset: step.offset);
    while (start > 0) {
      final above = _lineStartOf(content: content, offset: start - 1);
      final line = content.substring(above, start).trim();
      if (!line.startsWith('//') && !line.startsWith('/*') && !line.startsWith('*')) break;
      start = above;
    }
    final newline = content.indexOf('\n', step.end);
    final end = newline == -1 ? content.length : newline;
    return SourceRange(start, end - start);
  }

  static int _lineStartOf({required String content, required int offset}) =>
      offset <= 0 ? 0 : content.lastIndexOf('\n', offset - 1) + 1;
}
