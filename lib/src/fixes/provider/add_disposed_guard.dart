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
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/provider/disposed_guard.dart';

/// The quick fix of `disposed_after_await`: writes `if (disposed) return;`
/// between the `await` and the statement of the write.
///
/// ```dart
/// final tasks = await _tasks.load();
/// if (disposed) return;
/// state.tasks = tasks;
/// ```
///
/// In a callback that runs later, such as the one of `then` or of a
/// `Timer`, the check goes before the statement of the write, inside the
/// callback. A callback written with `=>` is left to change by hand.
///
/// It is not offered when the write and the `await` are one statement,
/// such as `state.tasks = await _tasks.load();`, which has to be split by
/// hand, nor when the function returns a value, which `return;` cannot
/// give.
final class AddDisposedGuard extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.addDisposedGuard',
    DartFixKindPriority.standard,
    'Add if (disposed) return;',
  );

  /// The fix for the diagnostic of [context].
  AddDisposedGuard({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.automatically;

  @override
  FixKind get fixKind => kind;

  @override
  FixKind get multiFixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final write = _write();
    final body = write?.thisOrAncestorOfType<FunctionBody>();
    final unguarded = write == null ? null : DisposedGuard.before(write);
    if (write == null ||
        body == null ||
        unguarded == null ||
        !(_returnsNothing(body) || _isCallbackWithoutValue(body))) {
      return;
    }
    final statement = _statementBefore(write, from: unguarded.from);
    final awaited = unguarded.node;
    if (statement == null ||
        (statement.offset <= awaited.offset && awaited.end <= statement.end)) {
      return;
    }
    final content = unitResult.content;
    final start =
        statement.beginToken.precedingComments?.offset ?? statement.offset;
    final lineStart = content.lastIndexOf('\n', start - 1) + 1;
    final indent = content.substring(lineStart, start);
    if (indent.trim().isNotEmpty) return;
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleInsertion(start, 'if (disposed) return;\n$indent');
    });
  }

  /// The write the diagnostic is on.
  AstNode? _write() {
    final offset = diagnosticOffset ?? selectionOffset;
    final length = diagnosticLength ?? selectionLength;
    for (
      AstNode? candidate = node;
      candidate != null && candidate.offset >= offset;
      candidate = candidate.parent
    ) {
      if (candidate.offset == offset && candidate.length == length) {
        return candidate;
      }
    }
    return null;
  }

  /// The statement that holds [write] in the innermost block that starts
  /// before [from], so that a check written before it runs after the
  /// `await`.
  static Statement? _statementBefore(AstNode write, {required int from}) {
    var child = write;
    for (
      var parent = write.parent;
      parent != null && parent is! FunctionBody;
      parent = parent.parent
    ) {
      if (parent is Block &&
          parent.offset <= from &&
          child is Statement &&
          child.offset >= from) {
        return child;
      }
      child = parent;
    }
    return null;
  }

  /// Whether [body] is the block of a callback that runs later, such as
  /// the one of `then`, and returns no value: `return;` ends it.
  static bool _isCallbackWithoutValue(FunctionBody body) {
    final function = body.parent;
    if (body is! BlockFunctionBody ||
        function is! FunctionExpression ||
        !DisposedGuard.runsLater(function)) {
      return false;
    }
    final returns = _ValueReturns();
    body.block.accept(returns);
    return !returns.found;
  }

  /// Whether the function of [body] returns `void`, `Future<void>` or
  /// `FutureOr<void>`, so that `return;` leaves it.
  static bool _returnsNothing(FunctionBody body) {
    final function = body.parent;
    final type = switch (function) {
      MethodDeclaration() => function.declaredFragment?.element.returnType,
      FunctionExpression() => function.declaredFragment?.element.returnType,
      _ => null,
    };
    if (type == null || type is VoidType) return type != null;
    if (type is InterfaceType &&
        (type.isDartAsyncFuture || type.isDartAsyncFutureOr) &&
        type.typeArguments.length == 1) {
      return type.typeArguments.first is VoidType;
    }
    return false;
  }
}

/// Whether a block returns a value, those of its closures left out.
final class _ValueReturns extends RecursiveAstVisitor<void> {
  bool found = false;

  @override
  void visitReturnStatement(ReturnStatement node) {
    if (node.expression != null) {
      found = true;
    }
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {}
}
