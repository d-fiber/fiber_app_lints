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

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';

/// One replacement of the text of a file.
final class HookEdit {
  /// Where the replaced text starts.
  final int offset;

  /// How long the replaced text is, `0` for an insertion.
  final int length;

  /// The text written in its place.
  final String text;

  /// [text] written over the [length] characters at [offset].
  const HookEdit({
    required this.offset,
    required this.length,
    required this.text,
  });
}

/// Moves a statement of a member of a provider, such as its constructor or
/// its `initState`, into one of its hooks, such as `initState` or `ready`.
///
/// The statement is written at the end of the hook, which is created after
/// `after` when the provider does not override it yet. The member it
/// leaves is removed when nothing else is in it, so an `initState` that
/// only opened a dialog becomes a `ready`:
///
/// ```dart
/// final move = HookMove(
///   content: unitResult.content,
///   owner: provider,
///   hook: 'ready',
///   contextName: 'context',
/// );
/// final edits = move.edits(
///   member: initState,
///   moved: statement,
///   removesMember: false,
///   removal: move.removeLines(statement),
///   after: initState,
/// );
/// ```
final class HookMove {
  /// The text of the file.
  final String content;

  /// The provider the statement moves inside.
  final ClassDeclaration owner;

  /// The name of the hook the statement moves to.
  final String hook;

  /// The name of the parameter of a new hook, and the name an existing hook
  /// must give its `BuildContext` when [contextElement] is read.
  final String contextName;

  /// The parameter of the member the statement leaves that becomes the one
  /// of the hook, or `null`.
  final Element? contextElement;

  /// The move of a statement of [owner] into its [hook].
  const HookMove({
    required this.content,
    required this.owner,
    required this.hook,
    required this.contextName,
    this.contextElement,
  });

  /// The statement of the block of [body] that holds [node], or `null` when
  /// [node] is not in a statement of it.
  static Statement? statementOf({
    required AstNode node,
    required FunctionBody body,
  }) {
    if (body is! BlockFunctionBody) return null;
    AstNode? current = node;
    while (current != null && !identical(current.parent, body.block)) {
      current = current.parent;
    }
    return current is Statement ? current : null;
  }

  /// The edits that move [moved], a statement of [member] or the
  /// expression of its `=>`, to the end of [hook].
  ///
  /// [member] is removed when [removesMember] is true, and the new hook,
  /// if the provider has none yet, takes its place. Otherwise [removal]
  /// takes [moved] out of [member], and the new hook is written after
  /// [after].
  ///
  /// `null` when the move would change what the code does: [moved] reads a
  /// variable of [member] or returns from it, or the hook is not a block.
  List<HookEdit>? edits({
    required ClassMember member,
    required AstNode moved,
    required bool removesMember,
    required HookEdit removal,
    required ClassMember after,
  }) {
    if (!_movable(member: member, moved: moved)) return null;
    final memberIndent = _indentOf(member.offset);
    final statementIndent = '$memberIndent  ';
    final start = startWithComments(moved);
    final text = _reindented(
      text: content.substring(start, moved.end),
      from: _indentOf(start).length,
      to: statementIndent.length,
    );
    final statement = moved is Expression ? '$text;' : text;
    final waits = _Waits.isIn(moved);
    final existing = _hookOf(owner);
    if (existing == null) {
      final signature = waits
          ? 'Future<void> $hook(BuildContext $contextName) async'
          : 'void $hook(BuildContext $contextName)';
      final method =
          '@override\n'
          '$memberIndent$signature {\n'
          '$statementIndent$statement\n'
          '$memberIndent}';
      return removesMember
          ? <HookEdit>[
              HookEdit(
                offset: member.offset,
                length: member.end - member.offset,
                text: method,
              ),
            ]
          : <HookEdit>[
              removal,
              HookEdit(
                offset: after.end,
                length: 0,
                text: '\n\n$memberIndent$method',
              ),
            ];
    }
    final body = existing.body;
    final parameters = existing.parameters?.parameters;
    final name = parameters == null || parameters.isEmpty
        ? null
        : parameters.first.name?.lexeme;
    if (body is! BlockFunctionBody ||
        (waits && !body.isAsynchronous) ||
        (contextElement != null && name != contextName)) {
      return null;
    }
    final block = body.block;
    final last = block.statements.lastOrNull;
    if (last is ReturnStatement) return null;
    final closing = block.rightBracket;
    final closingLine = content.lastIndexOf('\n', closing.offset - 1) + 1;
    final HookEdit insertion;
    if (last == null && closing.precedingComments == null) {
      insertion = HookEdit(
        offset: block.leftBracket.offset,
        length: closing.end - block.leftBracket.offset,
        text: '{\n$statementIndent$statement\n$memberIndent}',
      );
    } else if (content.substring(closingLine, closing.offset).trim().isEmpty) {
      insertion = HookEdit(
        offset: closingLine,
        length: 0,
        text: '$statementIndent$statement\n',
      );
    } else {
      insertion = HookEdit(
        offset: last?.end ?? block.leftBracket.end,
        length: 0,
        text: '\n$statementIndent$statement',
      );
    }
    return <HookEdit>[
      if (removesMember) removeMember(member) else removal,
      insertion,
    ];
  }

  /// Where [node] starts with the comments written on the lines above it,
  /// so that a statement moves with the comment that explains it. A comment
  /// at the end of the line before belongs to that line, and stays.
  int startWithComments(AstNode node) {
    if (node is! Statement) return node.offset;
    Token? comment = node.beginToken.precedingComments;
    while (comment != null && comment.type != TokenType.EOF) {
      final lineStart = content.lastIndexOf('\n', comment.offset - 1) + 1;
      if (content.substring(lineStart, comment.offset).trim().isEmpty) {
        return comment.offset;
      }
      comment = comment.next;
    }
    return node.offset;
  }

  /// The edit that removes [node] with the lines it is written on, when
  /// nothing else is written on them.
  HookEdit removeLines(AstNode node) {
    var start = startWithComments(node);
    final lineStart = content.lastIndexOf('\n', start - 1) + 1;
    if (content.substring(lineStart, start).trim().isEmpty) {
      start = lineStart;
    }
    var end = node.end;
    final lineEnd = content.indexOf('\n', end);
    if (lineEnd >= 0 && content.substring(end, lineEnd).trim().isEmpty) {
      end = lineEnd + 1;
    }
    return HookEdit(offset: start, length: end - start, text: '');
  }

  /// The edit that removes [member] with its lines and the blank line above
  /// it.
  HookEdit removeMember(ClassMember member) {
    final lines = removeLines(member);
    var start = lines.offset;
    if (start >= 1 && content[start - 1] == '\n') {
      final previous = content.lastIndexOf('\n', start - 2) + 1;
      if (content.substring(previous, start - 1).trim().isEmpty) {
        start = previous;
      }
    }
    return HookEdit(
      offset: start,
      length: lines.offset + lines.length - start,
      text: '',
    );
  }

  MethodDeclaration? _hookOf(ClassDeclaration declaration) {
    for (final member in declaration.body.members) {
      if (member is MethodDeclaration &&
          !member.isStatic &&
          member.name.lexeme == hook) {
        return member;
      }
    }
    return null;
  }

  /// Whether [moved] still means the same once out of [member]: it
  /// declares no variable the rest of [member] may read, reads no variable
  /// or parameter declared in [member] outside of it, other than
  /// [contextElement] and the parameters that set a field, and does not
  /// return from [member].
  bool _movable({required ClassMember member, required AstNode moved}) {
    if (moved is VariableDeclarationStatement ||
        moved is FunctionDeclarationStatement) {
      return false;
    }
    final reads = _Reads(moved);
    moved.accept(reads);
    if (reads.returns) return false;
    for (final element in reads.elements) {
      if (element == contextElement || element is FieldFormalParameterElement) {
        continue;
      }
      if (element is! LocalVariableElement &&
          element is! FormalParameterElement &&
          element is! LocalFunctionElement) {
        continue;
      }
      final offset = element.firstFragment.nameOffset;
      if (offset != null &&
          offset >= member.offset &&
          offset < member.end &&
          (offset < moved.offset || offset >= moved.end)) {
        return false;
      }
    }
    return true;
  }

  String _indentOf(int offset) {
    final lineStart = content.lastIndexOf('\n', offset - 1) + 1;
    var end = lineStart;
    while (end < content.length && content[end] == ' ') {
      end++;
    }
    return content.substring(lineStart, end);
  }

  /// [text] whose lines after the first move from the indentation [from]
  /// to [to].
  static String _reindented({
    required String text,
    required int from,
    required int to,
  }) {
    final lines = text.split('\n');
    final shift = to - from;
    if (shift == 0 || lines.length == 1) return text;
    return <String>[
      lines.first,
      for (final line in lines.skip(1))
        if (shift > 0)
          '${' ' * shift}$line'
        else
          _dedented(line: line, by: -shift),
    ].join('\n');
  }

  static String _dedented({required String line, required int by}) {
    var start = 0;
    while (start < by && start < line.length && line[start] == ' ') {
      start++;
    }
    return line.substring(start);
  }
}

/// Whether a statement waits, outside of its closures: it then moves to a
/// hook that is `async`.
final class _Waits extends RecursiveAstVisitor<void> {
  bool found = false;

  _Waits._();

  static bool isIn(AstNode node) {
    final waits = _Waits._();
    node.accept(waits);
    return waits.found;
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitAwaitExpression(AwaitExpression node) {
    found = true;
  }

  @override
  void visitForElement(ForElement node) {
    found = found || node.awaitKeyword != null;
    super.visitForElement(node);
  }

  @override
  void visitForStatement(ForStatement node) {
    found = found || node.awaitKeyword != null;
    super.visitForStatement(node);
  }
}

/// The elements a statement reads, and whether it returns from the
/// member it is written in.
final class _Reads extends RecursiveAstVisitor<void> {
  final AstNode moved;
  final Set<Element> elements = <Element>{};
  bool returns = false;

  _Reads(this.moved);

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    if (element != null) {
      elements.add(element);
    }
  }

  @override
  void visitReturnStatement(ReturnStatement node) {
    final closure = node.thisOrAncestorOfType<FunctionExpression>();
    if (closure == null || closure.offset < moved.offset) {
      returns = true;
    }
    super.visitReturnStatement(node);
  }
}
