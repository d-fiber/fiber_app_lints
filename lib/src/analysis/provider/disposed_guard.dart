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
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';

/// An `await` that a write of a provider can follow without a check of
/// `isDisposed` in between.
final class UnguardedAwait {
  /// The `await`, or the `await for` loop.
  final AstNode node;

  /// Where the code that runs after [node] and before the write starts:
  /// the end of the `await`, the end of the `await for` loop, or the start
  /// of the body of the loop the write is in.
  final int from;

  /// The [node] whose code runs again from [from].
  const UnguardedAwait(this.node, {required this.from});
}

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
    var last = function is FunctionExpression && runsLater(function) && !_isChecked(write, from: body.offset)
        ? UnguardedAwait(function, from: body.offset)
        : null;
    if (!body.isAsynchronous) return last;
    final awaits = _Awaits();
    body.accept(awaits);
    for (final node in awaits.nodes) {
      final from = _runsFrom(node, write: write);
      if (from == null || _isChecked(write, from: from)) continue;
      if (last == null || from > last.from) {
        last = UnguardedAwait(node, from: from);
      }
    }
    return last;
  }

  /// The methods of `Future` whose callback runs once the future completes.
  static const Set<String> _futureCallbacks = <String>{'then', 'catchError', 'whenComplete', 'timeout'};

  /// Whether [closure] runs later than the code that gives it: a callback
  /// of `then`, `catchError`, `whenComplete` or `timeout` of a `Future`,
  /// of `Timer`, `Timer.periodic`, `Future`, `Future.delayed`,
  /// `Future.microtask` or `scheduleMicrotask`.
  ///
  /// A callback of `listen` is left out: `.store(this)` cancels the
  /// subscription when the provider is disposed.
  static bool runsLater(FunctionExpression closure) {
    var argument = closure.parent;
    if (argument is NamedArgument) {
      argument = argument.parent;
    }
    final call = argument is ArgumentList ? argument.parent : null;
    return switch (call) {
      MethodInvocation() => _isFutureCallback(call),
      InstanceCreationExpression() => _isAsync(
        call.constructorName.type.element,
        names: const <String>{'Timer', 'Future'},
      ),
      _ => false,
    };
  }

  static bool _isFutureCallback(MethodInvocation call) {
    final element = call.methodName.element;
    if (element is TopLevelFunctionElement) {
      return element.name == 'scheduleMicrotask' && _isAsync(element, names: const <String>{'scheduleMicrotask'});
    }
    if (element is! MethodElement) return false;
    final owner = element.enclosingElement;
    return (_futureCallbacks.contains(element.name) && _isAsync(owner, names: const <String>{'Future'})) ||
        (element.isStatic && _isAsync(owner, names: const <String>{'Future', 'Timer'}));
  }

  /// Whether [element] is one of [names], declared by `dart:async`.
  static bool _isAsync(Element? element, {required Set<String> names}) =>
      element != null && names.contains(element.name) && element.library?.uri.toString() == 'dart:async';

  /// Whether [expression] is true when the provider is disposed: `isDisposed`,
  /// `isDisposed == true`, or one side of `||` that is.
  static bool meansDisposed(Expression expression) => _meansDisposed(expression, depth: 0);

  /// [meansDisposed], [depth] members deep.
  static bool _meansDisposed(Expression expression, {required int depth}) {
    final inner = expression.unParenthesized;
    if (_isDisposed(inner) || _isDisposedCheck(inner, depth: depth)) return true;
    if (inner is! BinaryExpression) return false;
    return switch (inner.operator.type) {
      TokenType.BAR_BAR =>
        _meansDisposed(inner.leftOperand, depth: depth) || _meansDisposed(inner.rightOperand, depth: depth),
      TokenType.EQ_EQ => _compares(inner, isTrue: true),
      _ => false,
    };
  }

  /// Whether [expression] is true only while the provider is alive:
  /// `!isDisposed`, `isDisposed == false`, or one side of `&&` that is.
  static bool meansAlive(Expression expression) {
    final inner = expression.unParenthesized;
    if (inner is PrefixExpression && inner.operator.type == TokenType.BANG) {
      return _isDisposed(inner.operand.unParenthesized);
    }
    if (inner is! BinaryExpression) return false;
    return switch (inner.operator.type) {
      TokenType.AMPERSAND_AMPERSAND => meansAlive(inner.leftOperand) || meansAlive(inner.rightOperand),
      TokenType.EQ_EQ => _compares(inner, isTrue: false),
      _ => false,
    };
  }

  /// Where the code after [node] and before [write] starts, or `null` when
  /// [node] never runs before [write]: it comes after it, sits in another
  /// branch, or leaves the function first.
  static int? _runsFrom(AstNode node, {required AstNode write}) {
    if (node is AwaitExpression && node.offset <= write.offset && write.end <= node.end) {
      return null;
    }
    final shared = _sharedAncestor(node, other: write);
    if (shared == null || _inOtherBranches(shared, first: node, second: write)) {
      return null;
    }
    if (_leavesBefore(node, shared: shared)) return null;
    if (node is ForStatement) {
      if (node.body.offset <= write.offset && write.end <= node.body.end) {
        return node.body.offset;
      }
      if (node.end <= write.offset) return node.end;
    } else if (node.offset < write.end) {
      return node.end;
    }
    for (AstNode? loop = shared; loop != null; loop = loop.parent) {
      if (loop is FunctionBody) return null;
      final loopBody = switch (loop) {
        ForStatement() => loop.body,
        WhileStatement() => loop.body,
        DoStatement() => loop.body,
        _ => null,
      };
      if (loopBody != null && loopBody.offset <= write.offset && write.end <= loopBody.end) {
        return _isCheckedAfter(node, until: loopBody) ? null : loopBody.offset;
      }
    }
    return null;
  }

  /// Whether a check of `isDisposed` that starts at [from] or after it stops
  /// the code before [write]: an `if (isDisposed) return;` of a block that
  /// holds [write], or an `if (!isDisposed)` around it.
  static bool _isChecked(AstNode write, {required int from}) {
    var child = write;
    for (var parent = write.parent; parent != null; parent = parent.parent) {
      if (parent is FunctionBody) return false;
      if (parent is IfStatement && _checksAfter(parent.expression, from: from)) {
        if (identical(child, parent.thenStatement) && meansAlive(parent.expression)) {
          return true;
        }
        if (identical(child, parent.elseStatement) && meansDisposed(parent.expression)) {
          return true;
        }
      }
      if (parent is Block) {
        for (final statement in parent.statements) {
          if (statement.offset >= child.offset) break;
          if (statement is IfStatement &&
              _checksAfter(statement.expression, from: from) &&
              statement.elseStatement == null &&
              meansDisposed(statement.expression) &&
              _leaves(statement.thenStatement)) {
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
  static bool _isCheckedAfter(AstNode node, {required AstNode until}) {
    var child = node;
    for (var parent = node.parent; parent != null; parent = parent.parent) {
      if (parent is Block) {
        for (final statement in parent.statements) {
          if (statement.offset < child.end) continue;
          if (statement is IfStatement &&
              statement.elseStatement == null &&
              meansDisposed(statement.expression) &&
              _leaves(statement.thenStatement)) {
            return true;
          }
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
    return first is IfStatement &&
        first.elseStatement == null &&
        meansDisposed(first.expression) &&
        _leaves(first.thenStatement);
  }

  /// Whether [condition] reads `isDisposed` after [from], such as
  /// `if (await confirm() && !isDisposed)`, where the await comes first.
  static bool _checksAfter(Expression condition, {required int from}) {
    final reads = _DisposedReads();
    condition.accept(reads);
    return reads.offsets.any((offset) => offset >= from);
  }

  /// Whether [statement] ends with `return` or `throw`.
  static bool _leaves(Statement statement) => switch (statement) {
    ReturnStatement() => true,
    ExpressionStatement(:final expression) => expression is ThrowExpression || expression is RethrowExpression,
    Block(:final statements) => statements.isNotEmpty && _leaves(statements.last),
    _ => false,
  };

  /// Whether [node] is in a block, inside [shared], that ends with
  /// `return` or `throw`: the code after that block never follows [node].
  static bool _leavesBefore(AstNode node, {required AstNode shared}) {
    for (AstNode? parent = node; parent != null && !identical(parent, shared); parent = parent.parent) {
      if (parent is Block && _leaves(parent)) return true;
    }
    return false;
  }

  /// Whether [first] and [second] sit in two branches of [shared] that
  /// never both run: the two sides of an `if` or of `? :`, or two cases.
  static bool _inOtherBranches(AstNode shared, {required AstNode first, required AstNode second}) {
    final branches = switch (shared) {
      IfStatement() => <AstNode?>[shared.thenStatement, shared.elseStatement],
      ConditionalExpression() => <AstNode?>[shared.thenExpression, shared.elseExpression],
      SwitchStatement() => shared.members,
      SwitchExpression() => shared.cases,
      _ => const <AstNode?>[],
    };
    final firstBranch = _branchOf(branches, node: first);
    final secondBranch = _branchOf(branches, node: second);
    return firstBranch != null && secondBranch != null && !identical(firstBranch, secondBranch);
  }

  static AstNode? _branchOf(List<AstNode?> branches, {required AstNode node}) {
    for (final branch in branches) {
      if (branch != null && branch.offset <= node.offset && node.end <= branch.end) {
        return branch;
      }
    }
    return null;
  }

  static AstNode? _sharedAncestor(AstNode node, {required AstNode other}) {
    for (AstNode? parent = node; parent != null; parent = parent.parent) {
      if (parent.offset <= other.offset && other.end <= parent.end) {
        return parent;
      }
    }
    return null;
  }

  static bool _compares(BinaryExpression node, {required bool isTrue}) {
    final left = node.leftOperand.unParenthesized;
    final right = node.rightOperand.unParenthesized;
    bool isValue(Expression side) => side is BooleanLiteral && side.value == isTrue;
    return (_isDisposed(left) && isValue(right)) || (_isDisposed(right) && isValue(left));
  }

  /// Whether [expression] calls a method, or reads a getter, of the same
  /// class that gives `true` when the provider is disposed:
  ///
  /// ```dart
  /// bool _isStale(int generation) {
  ///   if (isDisposed) return true;
  ///   return generation != state.generation;
  /// }
  /// ```
  ///
  /// [depth] counts the members followed so far, so that a member that
  /// calls itself ends.
  static bool _isDisposedCheck(Expression expression, {int depth = 0}) {
    final target = switch (expression) {
      MethodInvocation() => expression.target,
      PropertyAccess() => expression.target,
      _ => null,
    };
    final element = switch (expression) {
      MethodInvocation() => expression.methodName.element,
      SimpleIdentifier() => expression.element,
      PropertyAccess() => expression.propertyName.element,
      _ => null,
    };
    if (depth > 3 || element == null || (target != null && target is! ThisExpression)) return false;
    if (element is! MethodElement && element is! GetterElement) return false;
    return switch (_bodyOf(element: element, from: expression)) {
      ExpressionFunctionBody(:final expression) => _meansDisposed(expression, depth: depth + 1),
      BlockFunctionBody(:final block) => _startsWithDisposedTrue(block, depth: depth + 1),
      _ => false,
    };
  }

  /// The body of [element], declared in the class that holds [from].
  static FunctionBody? _bodyOf({required Element element, required AstNode from}) {
    final type = from.thisOrAncestorOfType<ClassDeclaration>();
    if (type == null) return null;
    for (final member in type.body.members) {
      if (member is MethodDeclaration && member.declaredFragment?.element == element) {
        final returnType = member.returnType;
        if (returnType is! NamedType || returnType.name.lexeme != 'bool') return null;
        return member.body;
      }
    }
    return null;
  }

  /// Whether [block] starts with `if (isDisposed) ... return true;`.
  static bool _startsWithDisposedTrue(Block block, {required int depth}) {
    final first = block.statements.firstOrNull;
    if (first is! IfStatement || first.elseStatement != null || !_meansDisposed(first.expression, depth: depth)) {
      return false;
    }
    final then = first.thenStatement;
    final last = then is Block ? then.statements.lastOrNull : then;
    return last is ReturnStatement && last.expression is BooleanLiteral && (last.expression! as BooleanLiteral).value;
  }

  /// Whether [expression] reads the `isDisposed` of `ProviderNotifier`.
  static bool _isDisposed(Expression expression) {
    final element = switch (expression) {
      SimpleIdentifier() => expression.element,
      PropertyAccess() => expression.propertyName.element,
      PrefixedIdentifier() => expression.identifier.element,
      _ => null,
    };
    if (element is! GetterElement || element.name != 'isDisposed') return false;
    final owner = element.baseElement.enclosingElement;
    return owner is InterfaceElement && owner.name == 'ProviderNotifier' && ProviderFile.isFramework(owner);
  }
}

/// Where a condition reads `isDisposed`.
final class _DisposedReads extends RecursiveAstVisitor<void> {
  final List<int> offsets = <int>[];

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (DisposedGuard.meansDisposed(node)) {
      offsets.add(node.offset);
    }
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (DisposedGuard.meansDisposed(node)) {
      offsets.add(node.offset);
    }
    super.visitMethodInvocation(node);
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
