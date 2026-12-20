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
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_members.dart';
import 'package:fiber_app_lints/src/fixes/leading_indent.dart';
import 'package:fiber_app_lints/src/fixes/removed_lines.dart';

/// The quick fix of `notify_in_loop`: moves the `notifyListeners();` of
/// the body of a loop after the loop.
///
/// ```dart
/// for (final task in state.tasks) {
///   task.isDone = true;
/// }
/// notifyListeners();
/// ```
///
/// It is offered when the notify is a statement of the body itself, run on
/// every turn, and the loop has no `return` or `throw`, which would leave
/// without the notify. The body of `forEach` counts as a loop. When the
/// loop is already followed by `notifyListeners();`, the notify is only
/// removed.
final class MoveNotifyAfterLoop extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.moveNotifyAfterLoop',
    DartFixKindPriority.standard,
    'Notify once, after the loop',
  );

  /// The fix for the diagnostic of [context].
  MoveNotifyAfterLoop({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final notify = node.thisOrAncestorOfType<MethodInvocation>();
    final statement = notify?.parent;
    final body = statement?.parent;
    if (notify == null || !ProviderMembers.isNotify(notify) || statement is! ExpressionStatement || body is! Block) {
      return;
    }
    final loop = _loopOf(body);
    final outer = loop?.parent;
    if (loop == null || outer is! Block || _Leaves.isIn(loop)) return;
    final content = unitResult.content;
    final indent = leadingIndent(content: content, offset: loop.offset);
    if (indent == null) return;
    final index = outer.statements.indexOf(loop);
    final next = index + 1 < outer.statements.length ? outer.statements[index + 1] : null;
    final isNotifiedAfter =
        next is ExpressionStatement && ProviderMembers.isNotify(next.expression) && next.expression is MethodInvocation;
    final range = removedLines(content: content, start: statement.offset, end: statement.end);
    await builder.addDartFileEdit(file, (builder) {
      builder.addDeletion(range);
      if (!isNotifiedAfter) {
        builder.addSimpleInsertion(loop.end, '\n${indent}notifyListeners();');
      }
    });
  }

  /// The statement of the loop whose body is [body]: a `for`, a `while`, a
  /// `do`, or `items.forEach((item) { ... });`.
  static Statement? _loopOf(Block body) {
    final parent = body.parent;
    if (parent is ForStatement && parent.awaitKeyword == null) return parent;
    if (parent is WhileStatement || parent is DoStatement) return parent as Statement;
    final function = parent is BlockFunctionBody ? parent.parent : null;
    final list = function is FunctionExpression ? function.parent : null;
    final call = list is ArgumentList ? list.parent : null;
    final statement = call is MethodInvocation && call.methodName.name == 'forEach' ? call.parent : null;
    return statement is ExpressionStatement ? statement : null;
  }
}

/// Whether a loop has a `return`, a `throw` or a labeled jump that leaves
/// it without running the code after it.
final class _Leaves extends RecursiveAstVisitor<void> {
  final bool isClosure;
  bool isFound = false;

  _Leaves({required this.isClosure});

  static bool isIn(Statement loop) {
    final leaves = _Leaves(isClosure: loop is ExpressionStatement);
    loop.accept(leaves);
    return leaves.isFound;
  }

  @override
  void visitReturnStatement(ReturnStatement node) {
    if (!isClosure) {
      isFound = true;
    }
  }

  @override
  void visitThrowExpression(ThrowExpression node) => isFound = true;

  @override
  void visitRethrowExpression(RethrowExpression node) => isFound = true;

  @override
  void visitBreakStatement(BreakStatement node) {
    if (node.label != null) {
      isFound = true;
    }
  }

  @override
  void visitContinueStatement(ContinueStatement node) {
    if (node.label != null) {
      isFound = true;
    }
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (isClosure && node.parent is ArgumentList && node.parent?.parent is MethodInvocation) {
      super.visitFunctionExpression(node);
    }
  }
}
