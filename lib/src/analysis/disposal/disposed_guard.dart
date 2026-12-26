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
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:fiber_app_lints/src/analysis/disposal/disposed_condition.dart';
import 'package:fiber_app_lints/src/analysis/disposal/later_callback.dart';
import 'package:fiber_app_lints/src/analysis/disposal/unguarded_await.dart';

/// The awaits of a function of a provider, and the checks of `isDisposed`
/// that stop them.
///
/// While a provider awaits, its screen can close and dispose it: what it
/// writes after is lost, and `notifyListeners()` throws. A check of
/// `isDisposed` after the `await` ends the method in time:
///
/// ```dart
/// final result = await _sync.sync();
/// if (isDisposed) {
///   return;
/// }
/// state.lastResult = result;
/// ```
final class DisposedGuard {
  const DisposedGuard._();

  /// The last `await` of the function of [write] that runs before it with
  /// no check of `isDisposed` in between, or `null` when every one is
  /// checked.
  ///
  /// Only the awaits of the function of [write] count, not those of the
  /// closures inside it, which run at another time.
  ///
  /// A closure that runs later, such as the callback of `then` or of a
  /// `Timer`, starts like the end of an `await`: the provider may be
  /// disposed when it runs, so its node is the closure itself.
  static UnguardedAwait? before(AstNode write) {
    final body = write.thisOrAncestorOfType<FunctionBody>();
    if (body == null) return null;
    final function = body.parent;
    var last =
        function is FunctionExpression &&
            LaterCallback.runsLater(function) &&
            !_isChecked(write: write, from: body.offset)
        ? UnguardedAwait(node: function, from: body.offset)
        : null;
    if (!body.isAsynchronous) return last;
    final awaits = _Awaits();
    body.accept(awaits);
    for (final node in awaits.nodes) {
      final from = _runsFrom(node: node, write: write);
      if (from == null || _isChecked(write: write, from: from)) continue;
      if (last == null || from > last.from) {
        last = UnguardedAwait(node: node, from: from);
      }
    }
    return last;
  }

  /// Where the code after [node] and before [write] starts, or `null` when
  /// [node] never runs before [write]: it comes after it, sits in another
  /// branch, or leaves the function first.
  static int? _runsFrom({required AstNode node, required AstNode write}) {
    if (node is AwaitExpression && node.offset <= write.offset && write.end <= node.end) return null;
    final shared = _sharedAncestor(node: node, other: write);
    if (shared == null || _inOtherBranches(shared: shared, first: node, second: write)) return null;
    if (_leavesBefore(node: node, shared: shared)) return null;
    if (node is ForStatement) {
      if (node.body.offset <= write.offset && write.end <= node.body.end) return node.body.offset;
      if (node.end <= write.offset) return node.end;
    }
    if (node is! ForStatement && node.offset < write.end) return node.end;
    for (AstNode? loop = shared; loop != null; loop = loop.parent) {
      if (loop is FunctionBody) return null;
      final loopBody = switch (loop) {
        ForStatement() => loop.body,
        WhileStatement() => loop.body,
        DoStatement() => loop.body,
        _ => null,
      };
      if (loopBody != null && loopBody.offset <= write.offset && write.end <= loopBody.end) {
        return _isCheckedAfter(node: node, until: loopBody) ? null : loopBody.offset;
      }
    }
    return null;
  }

  /// Whether a check of `isDisposed` that starts at [from] or after it stops
  /// the code before [write]: an `if (isDisposed) return;` of a block that
  /// holds [write], or an `if (!isDisposed)` around it.
  static bool _isChecked({required AstNode write, required int from}) {
    var child = write;
    for (var parent = write.parent; parent != null; parent = parent.parent) {
      if (parent is FunctionBody) return false;
      if (parent is IfStatement && DisposedCondition.readsAfter(condition: parent.expression, from: from)) {
        if (identical(child, parent.thenStatement) && DisposedCondition.meansAlive(parent.expression)) return true;
        if (identical(child, parent.elseStatement) && DisposedCondition.meansDisposed(parent.expression)) return true;
      }
      if (parent is Block) {
        for (final statement in parent.statements) {
          if (statement.offset >= child.offset) break;
          if (statement is IfStatement &&
              DisposedCondition.readsAfter(condition: statement.expression, from: from) &&
              DisposedCondition.isEarlyExit(statement)) {
            return true;
          }
        }
      }
      child = parent;
    }
    return false;
  }

  /// Whether an `if (isDisposed) return;` follows [node] before the end of
  /// [until], in a block that holds [node]: the loop that [until] is the
  /// body of never starts again after [node] without a check.
  static bool _isCheckedAfter({required AstNode node, required AstNode until}) {
    var child = node;
    for (var parent = node.parent; parent != null; parent = parent.parent) {
      if (parent is Block) {
        for (final statement in parent.statements) {
          if (statement.offset < child.end) continue;
          if (DisposedCondition.isEarlyExit(statement)) return true;
        }
      }
      if (identical(parent, until)) return false;
      child = parent;
    }
    return false;
  }

  /// Whether [body] starts with `if (isDisposed) return;`: a call of the
  /// member it belongs to writes nothing once the provider is disposed.
  static bool startsWithCheck(FunctionBody body) {
    if (body is! BlockFunctionBody) return false;
    final first = body.block.statements.firstOrNull;
    return first != null && DisposedCondition.isEarlyExit(first);
  }

  /// Whether [node] is in a block, inside [shared], that ends with
  /// `return` or `throw`: the code after that block never follows [node].
  static bool _leavesBefore({required AstNode node, required AstNode shared}) {
    for (AstNode? parent = node; parent != null && !identical(parent, shared); parent = parent.parent) {
      if (parent is Block && DisposedCondition.leaves(parent)) return true;
    }
    return false;
  }

  /// Whether [first] and [second] sit in two branches of [shared] that
  /// never both run: the two sides of an `if` or of `? :`, or two cases.
  static bool _inOtherBranches({required AstNode shared, required AstNode first, required AstNode second}) {
    final branches = switch (shared) {
      IfStatement() => <AstNode?>[shared.thenStatement, shared.elseStatement],
      ConditionalExpression() => <AstNode?>[shared.thenExpression, shared.elseExpression],
      SwitchStatement() => shared.members,
      SwitchExpression() => shared.cases,
      _ => const <AstNode?>[],
    };
    final firstBranch = _branchOf(branches: branches, node: first);
    final secondBranch = _branchOf(branches: branches, node: second);
    return firstBranch != null && secondBranch != null && !identical(firstBranch, secondBranch);
  }

  static AstNode? _branchOf({required List<AstNode?> branches, required AstNode node}) {
    for (final branch in branches) {
      if (branch != null && branch.offset <= node.offset && node.end <= branch.end) return branch;
    }
    return null;
  }

  static AstNode? _sharedAncestor({required AstNode node, required AstNode other}) {
    for (AstNode? parent = node; parent != null; parent = parent.parent) {
      if (parent.offset <= other.offset && other.end <= parent.end) return parent;
    }
    return null;
  }
}

/// The awaits and `await for` loops of a function, those of its closures
/// left out.
final class _Awaits extends RecursiveAstVisitor<void> {
  final List<AstNode> nodes = <AstNode>[];

  @override
  void visitAwaitExpression(AwaitExpression node) {
    nodes.add(node);
    super.visitAwaitExpression(node);
  }

  @override
  void visitForStatement(ForStatement node) {
    if (node.awaitKeyword != null) {
      nodes.add(node);
    }
    super.visitForStatement(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {}
}
