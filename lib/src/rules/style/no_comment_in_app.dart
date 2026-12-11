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

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/source/line_info.dart';

/// A warning on a comment in an app: an app only assembles what Fiber and
/// the services give, so its code reads without one.
///
/// What a screen does is in the names of its provider, its getters and its
/// methods. What a part of Fiber does is in the documentation of Fiber. A
/// comment of an app would repeat one or the other, then lie once the code
/// changes. The license header at the top of a file is not a comment of
/// the code and stays, and so does the notice that starts a generated
/// file, such as a theme file fiber forge writes,
/// `// GENERATED CODE - DO NOT MODIFY BY HAND`, with the lines of `//` right
/// under it. A quick fix removes the comment.
///
/// What tools and people read as an instruction stays too: the
/// `// ignore:` and `// ignore_for_file:` of the analyzer, `// @dart=`,
/// `// dart format off`, `// coverage:ignore-line`, and the `TODO`,
/// `FIXME`, `HACK` and `UNDONE` of work left to do, in a `//`, a `///` or
/// on a line of a block comment, with the lines indented under them that go
/// on with it:
///
/// ```dart
/// // ignore: unused_element
/// // TODO: read the total from the services
/// //   once they give it.
/// ```
///
/// Bad, then good:
///
/// ```dart
/// /// The total of the tasks.
/// String get totalText => format.money(_total);
///
/// String get totalText => format.money(_total);
/// ```
final class NoCommentInApp extends AnalysisRule {
  /// The diagnostic.
  static const LintCode code = LintCode(
    'no_comment_in_app',
    'An app holds no comment.',
    correctionMessage:
        'Remove the comment, and let the names of the code say what it '
        'does.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The first words of the license header every file starts with.
  static const String header = '// Copyright';

  /// The first line of the notice a generated file starts with.
  static const String generatedHeader = '// GENERATED CODE - DO NOT MODIFY BY HAND';

  /// The comments that tell a tool or a person what to do, which stay:
  /// directives of the analyzer, the formatter and the coverage, and the
  /// work left to do.
  static final RegExp instruction = RegExp(
    r'^(?://\s*(?:ignore(?:_for_file)?\s*:|@dart\s*=|dart\s+format\b|'
    r'coverage:ignore-)|(?://+|/\*+)\s*(?:TODO|FIXME|HACK|UNDONE)\b)',
  );

  /// A line of a block comment that starts the work left to do, as the
  /// analyzer reads it: ` * TODO: ...`.
  static final RegExp _workInBlock = RegExp(r'^[ \t]*\*?[ \t]*(?:TODO|FIXME|HACK|UNDONE)\b', multiLine: true);

  /// A line that goes on with the work left to do of the line above it,
  /// indented under it.
  static final RegExp _continued = RegExp(r'^//\s{2,}\S');

  /// Whether [comment] is an instruction, or goes on with the one of
  /// `previous` on the line above: it stays.
  static bool isInstruction({required String comment, required bool isPreviousInstruction}) =>
      instruction.hasMatch(comment) ||
      (comment.startsWith('/*') && _workInBlock.hasMatch(comment)) ||
      (isPreviousInstruction && _continued.hasMatch(comment));

  /// The rule, as the plugin registers it.
  NoCommentInApp()
    : super(name: 'no_comment_in_app', description: 'The code of an app, its tests included, has no comment.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the comments that break [NoCommentInApp].
final class _Visitor extends SimpleAstVisitor<void> {
  final NoCommentInApp rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    if ((context.currentUnit?.file.path ?? '').endsWith('.g.dart')) return;
    final headerEnd = _headerEnd(comment: node.beginToken.precedingComments, lines: node.lineInfo);
    Token? token = node.beginToken;
    while (token != null) {
      _report(comment: token.precedingComments, headerEnd: headerEnd, lines: node.lineInfo);
      if (token.isEof) break;
      token = token.next;
    }
  }

  /// Reports the comments from [comment] on, past the header: one range
  /// for each run of comments that no blank line splits.
  void _report({required Token? comment, required int headerEnd, required LineInfo lines}) {
    Token? first;
    Token? last;
    Token? instruction;
    for (var next = comment; next != null; next = next.next) {
      if (next.end <= headerEnd) continue;
      final isFollowing =
          instruction != null &&
          lines.getLocation(next.offset).lineNumber == lines.getLocation(instruction.end).lineNumber + 1;
      if (NoCommentInApp.isInstruction(comment: next.lexeme, isPreviousInstruction: isFollowing)) {
        instruction = next;
        if (first != null && last != null) {
          rule.reportAtOffset(first.offset, last.end - first.offset);
        }
        first = null;
        last = null;
        continue;
      }
      instruction = null;
      if (first != null &&
          last != null &&
          lines.getLocation(next.offset).lineNumber - lines.getLocation(last.end).lineNumber > 1) {
        rule.reportAtOffset(first.offset, last.end - first.offset);
        first = null;
      }
      first ??= next;
      last = next;
    }
    if (first == null || last == null) return;
    rule.reportAtOffset(first.offset, last.end - first.offset);
  }

  /// Where the license header or the notice of a generated file ends: the
  /// lines of `//` from the start of the file, the first one starting with
  /// [NoCommentInApp.header] or [NoCommentInApp.generatedHeader], each on
  /// the line after the one before, whatever ends the lines.
  static int _headerEnd({required Token? comment, required LineInfo lines}) {
    if (comment == null ||
        lines.getLocation(comment.offset).lineNumber != 1 ||
        (!comment.lexeme.startsWith(NoCommentInApp.header) &&
            !comment.lexeme.startsWith(NoCommentInApp.generatedHeader))) {
      return 0;
    }
    var end = 0;
    var line = 0;
    for (Token? next = comment; next != null; next = next.next) {
      final isLine = next.lexeme.startsWith('//') && !next.lexeme.startsWith('///');
      final nextLine = lines.getLocation(next.offset).lineNumber;
      if (!isLine || (line > 0 && nextLine != line + 1)) break;
      end = next.end;
      line = nextLine;
    }
    return end;
  }
}
