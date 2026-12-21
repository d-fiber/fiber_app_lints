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
import 'package:fiber_app_lints/src/analysis/provider/provider_members.dart';
import 'package:fiber_app_lints/src/analysis/provider/state_change.dart';
import 'package:fiber_app_lints/src/rules/provider/notify_after_write.dart';

/// Where the notifies of a provider run, path by path: the ones that tell
/// the view nothing new, and the ones that run again and again in a loop.
///
/// `notifyListeners()` is synchronous: the first one of a turn evaluates
/// every `ProviderBuilder` at once, the next ones of the same turn wait for
/// the next frame. Between two notifies with no `await` in between, the
/// view has not been built yet, so it only ever shows the last one: the
/// first is wasted work. An `await` lets a frame pass, so a notify before
/// it, such as the one that shows a loader, is shown.
///
/// Each method of the provider, and each closure that runs later, such as
/// the one of `listen`, is read on every path: `if`, `switch`, `try`,
/// `return`, loops, `await`. A call to a member of the file counts for what
/// that member does before its first `await`.
///
/// ```dart
/// final flow = NotifyFlow.of(members);
/// flow.repeated; // the notifies with nothing new since the last one
/// flow.followed; // the notifies another one always follows
/// flow.looping; // the notifies that run once per turn of a loop
/// ```
final class NotifyFlow {
  static final Expando<NotifyFlow> _flows = Expando<NotifyFlow>('notify flow');

  /// The provider, with the code of its file it calls.
  final ProviderMembers members;

  /// The notifies that run with nothing changed and no `await` since the
  /// previous notify, on every path.
  final List<MethodInvocation> repeated = <MethodInvocation>[];

  /// The notifies that another notify follows on every path, before any
  /// `await` and before the method ends.
  final List<MethodInvocation> followed = <MethodInvocation>[];

  /// The notifies, and the calls to members that notify, that a loop runs
  /// again with no `await` in between.
  final List<AstNode> looping = <AstNode>[];

  final Map<Element, _Summary> _summaries = <Element, _Summary>{};

  NotifyFlow._(this.members) {
    for (final body in _rootsOf(members.provider.declaration)) {
      _readRoot(body);
    }
  }

  /// The flow of the provider of [members], read once per provider.
  factory NotifyFlow.of(ProviderMembers members) => _flows[members.provider.declaration] ??= NotifyFlow._(members);

  /// Whether [node], a call to a member of the file, notifies before its
  /// first `await` on at least one path.
  bool mayNotify(AstNode node) {
    final callee = members.calleeOf(node);
    return callee != null && _summaryOf(callee).mayNotify;
  }

  /// Whether [node], a call to a member of the file, notifies on every
  /// path before its first `await`.
  bool alwaysNotifies(AstNode node) {
    final callee = members.calleeOf(node);
    return callee != null && _summaryOf(callee).isFollowing;
  }

  void _readRoot(FunctionBody body) {
    final first = _Run(flow: this, isRoot: true, ignored: const <MethodInvocation>[]);
    first.read(body, start: _State.start);
    for (final entry in first.seen.entries) {
      final status = entry.value;
      if (!first.inLoop.contains(entry.key) && status.mayBeNotified && !status.mayBeFresh) {
        repeated.add(entry.key);
      }
    }
    for (final node in first.repeats) {
      if (!looping.contains(node)) {
        looping.add(node);
      }
    }
    final second = _Run(flow: this, isRoot: true, ignored: repeated);
    second.read(body, start: _State.start);
    for (final notify in second.seen.keys) {
      if (!second.inLoop.contains(notify) && !second.escaped.contains(notify) && !repeated.contains(notify)) {
        followed.add(notify);
      }
    }
  }

  _Summary _summaryOf(Element member) {
    final known = _summaries[member];
    if (known != null) return known;
    _summaries[member] = _Summary.unknown;
    final body = members.bodies[member];
    if (body == null) return _summaries[member] = _Summary.none;
    final sentinel = Object();
    final fromNotified = _Run(flow: this, isRoot: false, ignored: const <MethodInvocation>[]);
    fromNotified.read(
      body,
      start: _State(isReachable: true, mayBeNotified: true, mayBeFresh: false, pending: <Object>[sentinel]),
    );
    final fromFresh = _Run(flow: this, isRoot: false, ignored: const <MethodInvocation>[]);
    fromFresh.read(
      body,
      start: _State(isReachable: true, mayBeNotified: false, mayBeFresh: true, pending: <Object>[sentinel]),
    );
    return _summaries[member] = _Summary(
      isFollowing: !fromFresh.escaped.contains(sentinel) && fromFresh.exit.isReachable,
      afterNotified: fromNotified.exit,
      afterFresh: fromFresh.exit,
      isChanging: fromFresh.isChanging || fromNotified.isChanging,
      mayNotify: fromFresh.mayNotify,
    );
  }

  /// The bodies read on their own: the methods and constructors of the
  /// provider, and the closures in them that run later.
  static List<FunctionBody> _rootsOf(ClassDeclaration provider) {
    final roots = <FunctionBody>[];
    for (final member in provider.body.members) {
      final body = switch (member) {
        MethodDeclaration() => member.body,
        ConstructorDeclaration() => member.body,
        _ => null,
      };
      if (body != null) {
        roots.add(body);
      }
      final closures = _LaterClosures();
      member.accept(closures);
      roots.addAll(closures.found);
    }
    return roots;
  }

  /// Whether [closure] runs where it is written, before the code after it.
  static bool runsOnTheSpot(FunctionExpression closure) =>
      Inline.runsOnTheSpot(closure) && !closure.body.isAsynchronous;
}

/// What the code of a member of the file does where it is called, before
/// its first `await`.
final class _Summary {
  /// What a member the reading is still inside, or calls through a cycle,
  /// may do.
  static const _Summary unknown = _Summary(
    isFollowing: false,
    afterNotified: _State.unknown,
    afterFresh: _State.unknown,
    isChanging: true,
    mayNotify: false,
  );

  /// A member without a body, which does nothing the reading sees.
  static const _Summary none = _Summary(
    isFollowing: false,
    afterNotified: _State(isReachable: true, mayBeNotified: true, mayBeFresh: false, pending: <Object>[]),
    afterFresh: _State(isReachable: true, mayBeNotified: false, mayBeFresh: true, pending: <Object>[]),
    isChanging: false,
    mayNotify: false,
  );

  /// Whether it notifies on every path.
  final bool isFollowing;

  /// The state at its end when it is called right after a notify.
  final _State afterNotified;

  /// The state at its end when it is called after a change.
  final _State afterFresh;

  /// Whether it may change something.
  final bool isChanging;

  /// Whether it notifies on at least one path.
  final bool mayNotify;

  const _Summary({
    required this.isFollowing,
    required this.afterNotified,
    required this.afterFresh,
    required this.isChanging,
    required this.mayNotify,
  });
}

/// What is known on the paths that reach a point of a body.
final class _State {
  /// No path reaches the point.
  static const _State unreachable = _State(
    isReachable: false,
    mayBeNotified: false,
    mayBeFresh: false,
    pending: <Object>[],
  );

  /// Anything may have happened before the point.
  static const _State unknown = _State(isReachable: true, mayBeNotified: true, mayBeFresh: true, pending: <Object>[]);

  /// Whether a path reaches the point.
  final bool isReachable;

  /// Whether, on a path, the last thing done was a notify.
  final bool mayBeNotified;

  /// Whether, on a path, something changed or was awaited since the last
  /// notify, or nothing was notified yet.
  final bool mayBeFresh;

  /// The notifies run on a path with no notify after them yet.
  final List<Object> pending;

  /// The notifies run in a loop, on a path that has not left it yet.
  final List<AstNode> looping;

  const _State({
    required this.isReachable,
    required this.mayBeNotified,
    required this.mayBeFresh,
    required this.pending,
    this.looping = const <AstNode>[],
  });

  /// The start of a body.
  static const _State start = _State(isReachable: true, mayBeNotified: false, mayBeFresh: true, pending: <Object>[]);

  _State copyWith({bool? mayBeNotified, bool? mayBeFresh, List<Object>? pending, List<AstNode>? looping}) => _State(
    isReachable: isReachable,
    mayBeNotified: mayBeNotified ?? this.mayBeNotified,
    mayBeFresh: mayBeFresh ?? this.mayBeFresh,
    pending: pending ?? this.pending,
    looping: looping ?? this.looping,
  );

  /// The paths of this state and of [other].
  _State merge(_State other) {
    if (!other.isReachable) return this;
    if (!isReachable) return other;
    return _State(
      isReachable: true,
      mayBeNotified: mayBeNotified || other.mayBeNotified,
      mayBeFresh: mayBeFresh || other.mayBeFresh,
      pending: _union(first: pending, second: other.pending),
      looping: _union(first: looping, second: other.looping),
    );
  }

  static List<T> _union<T>({required List<T> first, required List<T> second}) {
    if (second.isEmpty) return first;
    if (first.isEmpty) return second;
    return <T>[...first, ...second.where((item) => !first.contains(item))];
  }
}

/// A statement that `break`, `continue` or a `return` of a closure jumps
/// out of: a loop, a `switch`, a labeled statement, or a closure that runs
/// on the spot.
final class _Jump {
  /// The statement or the closure.
  final AstNode node;

  /// The labels of [node].
  final List<String> labels;

  /// Whether `continue` goes back to its start.
  final bool isLoop;

  /// Whether its `return` ends one turn of it.
  final bool isClosure;

  /// Whether its body awaits, so that a notify in it is shown each turn.
  final bool isAwaiting;

  /// The paths that leave it with `break`.
  _State breaks = _State.unreachable;

  /// The paths that go back to its start, with `continue`, the end of its
  /// body, or the `return` of a closure.
  _State continues = _State.unreachable;

  _Jump({
    required this.node,
    required this.labels,
    required this.isLoop,
    required this.isClosure,
    required this.isAwaiting,
  });
}

/// One reading of a body, path by path, with what is known at the point
/// read in [current].
final class _Run {
  /// The functions of the `dart:` libraries that only log or wrap.
  static const List<String> _quiet = <String>['print', 'debugPrint', 'unawaited'];

  /// The flow the run belongs to, with the summaries of the members.
  final NotifyFlow flow;

  /// Whether the body is read for itself, where an `await` lets the view
  /// show what was notified, rather than for a call, where the first
  /// `await` hands back to the caller.
  final bool isRoot;

  /// The notifies read as if they were not written.
  final List<MethodInvocation> ignored;

  /// What each notify of the body is preceded by, on all its paths.
  final Map<MethodInvocation, _State> seen = <MethodInvocation, _State>{};

  /// The notifies read inside a loop.
  final List<MethodInvocation> inLoop = <MethodInvocation>[];

  /// The notifies that reach an `await` or the end with no notify after
  /// them, on a path.
  final List<Object> escaped = <Object>[];

  /// The notifies run again by a loop.
  final List<AstNode> repeats = <AstNode>[];

  /// The paths that end the body.
  _State exit = _State.unreachable;

  /// Whether something may change on a path.
  bool isChanging = false;

  /// Whether a notify runs on a path.
  bool mayNotify = false;

  /// What is known at the point read.
  _State current = _State.unreachable;
  final List<_Jump> _jumps = <_Jump>[];

  _Run({required this.flow, required this.isRoot, required this.ignored});

  /// Reads [body] from [start].
  void read(FunctionBody body, {required _State start}) {
    current = start;
    switch (body) {
      case BlockFunctionBody():
        _statement(body.block);
      case ExpressionFunctionBody():
        _node(body.expression);
      default:
    }
    _leave();
  }

  /// Ends the paths of [current]: their pending notifies were needed.
  void _leave() {
    final state = current;
    current = _State.unreachable;
    if (!state.isReachable) return;
    _escape(state.pending);
    exit = exit.merge(state.copyWith(pending: const <Object>[], looping: const <AstNode>[]));
  }

  /// Ends the paths of [current] with an exception: their pending notifies
  /// were needed, and the caller does not go on after the call.
  void _throw() {
    if (current.isReachable) {
      _escape(current.pending);
    }
    current = _State.unreachable;
  }

  void _escape(List<Object> pending) {
    for (final notify in pending) {
      if (!escaped.contains(notify)) {
        escaped.add(notify);
      }
    }
  }

  /// Reads [branch] from [current], and keeps the paths that skip it too.
  void _maybe(void Function() branch) {
    final before = current;
    branch();
    current = current.merge(before);
  }

  void _statement(Statement node) {
    if (!current.isReachable) return;
    switch (node) {
      case Block():
        node.statements.forEach(_statement);
      case ExpressionStatement():
        _node(node.expression);
      case IfStatement():
        _if(node);
      case ReturnStatement():
        _node(node.expression);
        _return();
      case BreakStatement():
        final target = _target(node.label?.name.lexeme, isContinue: false);
        if (target == null) {
          _leave();
        } else {
          target.breaks = target.breaks.merge(current);
          current = _State.unreachable;
        }
      case ContinueStatement():
        final target = _target(node.label?.name.lexeme, isContinue: true);
        if (target == null) {
          _leave();
        } else {
          target.continues = target.continues.merge(current);
          current = _State.unreachable;
        }
      case LabeledStatement():
        _labeled(node.statement, labels: <String>[for (final label in node.labels) label.name.lexeme]);
      case ForStatement() || WhileStatement() || DoStatement() || SwitchStatement():
        _labeled(node, labels: const <String>[]);
      case TryStatement():
        _try(node);
      case AssertStatement() || FunctionDeclarationStatement() || EmptyStatement():
        return;
      default:
        _children(node);
    }
  }

  void _if(IfStatement node) {
    _node(node.expression);
    final caseClause = node.caseClause;
    if (caseClause != null) {
      _children(caseClause);
    }
    final condition = current;
    _statement(node.thenStatement);
    final then = current;
    current = condition;
    final otherwise = node.elseStatement;
    if (otherwise != null) {
      _statement(otherwise);
    }
    current = current.merge(then);
  }

  void _labeled(Statement node, {required List<String> labels}) {
    switch (node) {
      case ForStatement():
        _for(node, labels: labels);
      case WhileStatement():
        _node(node.condition);
        _loop(node, labels: labels, body: () => _statement(node.body));
      case DoStatement():
        final jump = _push(node, labels: labels, isLoop: true, isClosure: false);
        _statement(node.body);
        current = current.merge(jump.continues);
        _repeat(jump);
        _jumps.removeLast();
        _node(node.condition);
        current = current.merge(jump.breaks);
      case SwitchStatement():
        _switch(node, labels: labels);
      default:
        final jump = _push(node, labels: labels, isLoop: false, isClosure: false);
        _statement(node);
        _jumps.removeLast();
        current = current.merge(jump.breaks);
    }
  }

  void _for(ForStatement node, {required List<String> labels}) {
    final parts = node.forLoopParts;
    switch (parts) {
      case ForEachParts():
        _node(parts.iterable);
      case ForPartsWithDeclarations():
        _node(parts.variables);
      case ForPartsWithExpression():
        _node(parts.initialization);
      case ForPartsWithPattern():
        _node(parts.variables);
    }
    if (parts is ForParts) {
      _node(parts.condition);
    }
    final isAwaitFor = node.awaitKeyword != null;
    _loop(
      node,
      labels: labels,
      isAwaiting: isAwaitFor,
      body: () {
        if (isAwaitFor) {
          _await();
        }
        _statement(node.body);
      },
      next: parts is ForParts ? () => parts.updaters.forEach(_node) : null,
    );
  }

  /// Reads a loop as run zero or one time, and records the notifies of
  /// [body] that the next turn runs again.
  void _loop(
    AstNode node, {
    required List<String> labels,
    required void Function() body,
    void Function()? next,
    bool isAwaiting = false,
  }) {
    final start = current;
    final jump = _push(node, labels: labels, isLoop: true, isClosure: false, isAwaiting: isAwaiting);
    body();
    current = current.merge(jump.continues);
    _repeat(jump);
    _jumps.removeLast();
    if (next != null) {
      next();
    }
    current = current.merge(start).merge(jump.breaks);
  }

  void _switch(SwitchStatement node, {required List<String> labels}) {
    _node(node.expression);
    final start = current;
    final jump = _push(node, labels: labels, isLoop: false, isClosure: false);
    var end = node.members.any((member) => member is SwitchDefault) ? _State.unreachable : start;
    for (final member in node.members) {
      current = start;
      if (member is SwitchPatternCase) {
        _children(member.guardedPattern);
      }
      if (member.statements.isNotEmpty) {
        member.statements.forEach(_statement);
        end = end.merge(current);
      }
    }
    _jumps.removeLast();
    current = end.merge(jump.breaks);
  }

  _Jump _push(
    AstNode node, {
    required List<String> labels,
    required bool isLoop,
    required bool isClosure,
    bool isAwaiting = false,
  }) {
    final jump = _Jump(
      node: node,
      labels: labels,
      isLoop: isLoop,
      isClosure: isClosure,
      isAwaiting: isAwaiting || (isLoop && _Awaits.isIn(node)),
    );
    _jumps.add(jump);
    return jump;
  }

  /// Records the notifies of [jump] that its next turn runs again.
  void _repeat(_Jump jump) {
    if (!isRoot || jump.isAwaiting || !current.isReachable) return;
    for (final node in current.looping) {
      if (node.offset >= jump.node.offset && node.end <= jump.node.end && !repeats.contains(node)) {
        repeats.add(node);
      }
    }
  }

  _Jump? _target(String? label, {required bool isContinue}) {
    for (final jump in _jumps.reversed) {
      if (jump.isClosure) return null;
      final isTarget = label != null
          ? jump.labels.contains(label)
          : jump.isLoop || (!isContinue && jump.node is SwitchStatement);
      if (isTarget) return jump;
    }
    return null;
  }

  /// Ends the paths of [current] with a `return`: the end of the body, or
  /// of one turn of the closure that runs on the spot it is in.
  void _return() {
    for (final jump in _jumps.reversed) {
      if (jump.isClosure) {
        jump.continues = jump.continues.merge(current);
        current = _State.unreachable;
        return;
      }
    }
    _leave();
  }

  /// Reads a `try`: a statement of its body may throw, so its `catch`
  /// clauses start from any point between two of them.
  void _try(TryStatement node) {
    var caught = current;
    for (final statement in node.body.statements) {
      _statement(statement);
      caught = caught.merge(current);
    }
    var end = current;
    for (final clause in node.catchClauses) {
      current = caught;
      _statement(clause.body);
      end = end.merge(current);
    }
    current = end;
    final finallyBlock = node.finallyBlock;
    if (finallyBlock != null) {
      _statement(finallyBlock);
    }
  }

  void _children(AstNode node) {
    for (final child in node.childEntities.whereType<AstNode>()) {
      _node(child);
    }
  }

  void _node(AstNode? node) {
    if (node == null || !current.isReachable) return;
    switch (node) {
      case Statement():
        _statement(node);
      case FunctionExpression():
        _closure(node);
      case ConditionalExpression():
        _node(node.condition);
        final condition = current;
        _node(node.thenExpression);
        final then = current;
        current = condition;
        _node(node.elseExpression);
        current = current.merge(then);
      case BinaryExpression() when _isShortCircuit(node.operator.type):
        _node(node.leftOperand);
        _maybe(() => _node(node.rightOperand));
      case IfElement():
        _node(node.expression);
        final condition = current;
        _node(node.thenElement);
        final then = current;
        current = condition;
        _node(node.elseElement);
        current = current.merge(then);
      case ForElement():
        _maybe(() => _children(node));
      case SwitchExpression():
        _node(node.expression);
        final start = current;
        var end = _State.unreachable;
        for (final branch in node.cases) {
          current = start;
          _children(branch.guardedPattern);
          _node(branch.expression);
          end = end.merge(current);
        }
        current = end;
      case AwaitExpression():
        _node(node.expression);
        _await();
      case ThrowExpression():
        _node(node.expression);
        _throw();
      case RethrowExpression():
        _throw();
      case CascadeExpression():
        _node(node.target);
        if (node.isNullAware) {
          _maybe(() => node.cascadeSections.forEach(_node));
        } else {
          node.cascadeSections.forEach(_node);
        }
      case MethodInvocation():
        _node(node.target);
        if (node.isNullAware) {
          _maybe(() => _invoke(node));
        } else {
          _invoke(node);
        }
      case AssignmentExpression():
        if (node.leftHandSide is! SimpleIdentifier) {
          _node(node.leftHandSide);
        }
        if (node.operator.type == TokenType.QUESTION_QUESTION_EQ) {
          _maybe(() => _assign(node));
        } else {
          _assign(node);
        }
      case PrefixExpression() when node.operator.type.isIncrementOperator:
        _node(node.operand);
        _write(node);
      case PostfixExpression() when node.operator.type.isIncrementOperator:
        _node(node.operand);
        _write(node);
      default:
        _children(node);
    }
  }

  static bool _isShortCircuit(TokenType type) =>
      type == TokenType.AMPERSAND_AMPERSAND || type == TokenType.BAR_BAR || type == TokenType.QUESTION_QUESTION;

  void _invoke(MethodInvocation node) {
    _node(node.argumentList);
    _call(node);
  }

  void _assign(AssignmentExpression node) {
    _node(node.rightHandSide);
    _write(node);
  }

  /// Reads a closure where it is written when it runs there: once, or
  /// once per item, where its `return` ends one turn.
  void _closure(FunctionExpression closure) {
    if (!NotifyFlow.runsOnTheSpot(closure)) return;
    final isOnce = _isOnce(closure);
    final start = current;
    final jump = _push(closure, labels: const <String>[], isLoop: !isOnce, isClosure: true);
    final body = closure.body;
    switch (body) {
      case BlockFunctionBody():
        _statement(body.block);
      case ExpressionFunctionBody():
        _node(body.expression);
      default:
    }
    current = current.merge(jump.continues);
    if (!isOnce) {
      _repeat(jump);
    }
    _jumps.removeLast();
    if (closure.parent is! FunctionExpressionInvocation) {
      current = current.merge(start);
    }
  }

  /// Whether [closure] runs at most once: called at once, or the callback
  /// of `putIfAbsent` or `update` of a map.
  static bool _isOnce(FunctionExpression closure) {
    final parent = closure.parent;
    if (parent is FunctionExpressionInvocation) return true;
    final list = parent is NamedArgument ? parent.parent : parent;
    final call = list is ArgumentList ? list.parent : null;
    return call is MethodInvocation && (call.methodName.name == 'putIfAbsent' || call.methodName.name == 'update');
  }

  bool get _isInLoop => _jumps.any((jump) => jump.isLoop);

  void _await() {
    if (!current.isReachable) return;
    if (!isRoot) {
      _leave();
      return;
    }
    _escape(current.pending);
    current = current.copyWith(
      mayBeNotified: false,
      mayBeFresh: true,
      pending: const <Object>[],
      looping: const <AstNode>[],
    );
  }

  void _change() {
    isChanging = true;
    current = current.copyWith(mayBeNotified: false, mayBeFresh: true);
  }

  void _notify(MethodInvocation node) {
    if (ignored.contains(node)) return;
    mayNotify = true;
    final isInLoop = _isInLoop;
    if (isRoot) {
      final before = seen[node];
      seen[node] = before == null ? current : before.merge(current);
      if (isInLoop && !inLoop.contains(node)) {
        inLoop.add(node);
      }
    }
    current = current.copyWith(
      mayBeNotified: true,
      mayBeFresh: false,
      pending: isRoot ? <Object>[node] : const <Object>[],
      looping: isInLoop ? <AstNode>[...current.looping, node] : current.looping,
    );
  }

  void _call(MethodInvocation node) {
    if (!current.isReachable) return;
    if (ProviderMembers.isNotify(node)) {
      _notify(node);
      return;
    }
    final callee = flow.members.calleeOf(node);
    if (callee != null) {
      _member(node, callee: callee);
    } else if (_changesSomething(node)) {
      _change();
    }
  }

  void _write(Expression node) {
    if (!current.isReachable) return;
    final callee = flow.members.calleeOf(node);
    if (callee != null) {
      _member(node, callee: callee);
      return;
    }
    final written = switch (node) {
      AssignmentExpression() => node.leftHandSide,
      PrefixExpression() => node.operand,
      PostfixExpression() => node.operand,
      _ => null,
    };
    if (written is SimpleIdentifier) {
      final element = written.element;
      if (element is LocalVariableElement || element is FormalParameterElement) return;
    }
    _change();
  }

  /// Reads a call to [callee], a member of the file, as what it does
  /// before its first `await`.
  void _member(AstNode node, {required Element callee}) {
    final summary = flow._summaryOf(callee);
    if (summary.isChanging) {
      isChanging = true;
    }
    if (summary.mayNotify) {
      mayNotify = true;
    }
    final state = current;
    var after = _State.unreachable;
    if (state.mayBeNotified) {
      after = after.merge(summary.afterNotified);
    }
    if (state.mayBeFresh || !state.mayBeNotified) {
      after = after.merge(summary.afterFresh);
    }
    if (!after.isReachable) {
      _leave();
      return;
    }
    current = after.copyWith(
      pending: summary.isFollowing ? const <Object>[] : state.pending,
      looping: summary.mayNotify && _isInLoop ? <AstNode>[...state.looping, node] : state.looping,
    );
  }

  /// Whether a call that is not to a member of the file may change what
  /// the view shows: anything but a read of `dart:` or of Flutter, a log,
  /// or a print.
  bool _changesSomething(MethodInvocation node) {
    final element = node.methodName.element;
    final library = element?.library?.uri.toString() ?? '';
    if (library.startsWith('dart:') || library.startsWith('package:flutter/')) {
      if (_quiet.contains(node.methodName.name)) return false;
      final target = node.realTarget;
      if (target == null) {
        return node.argumentList.arguments.any(
          (argument) => flow.members.changes.readsState(argument.argumentExpression),
        );
      }
      return StateChange.mutations.contains(node.methodName.name) || flow.members.changes.readsState(target);
    }
    return !_isLog(node.realTarget);
  }

  /// Whether [target] starts at `log`, the log groups of the provider.
  static bool _isLog(Expression? target) {
    Expression? current = target;
    while (current != null) {
      final next = switch (current) {
        PrefixedIdentifier() => current.prefix,
        PropertyAccess() => current.realTarget,
        MethodInvocation() => current.realTarget,
        _ => null,
      };
      if (next == null) {
        final element = current is SimpleIdentifier ? current.element : null;
        final owner = element?.enclosingElement;
        return element is PropertyAccessorElement &&
            element.name == 'log' &&
            owner is InterfaceElement &&
            ProviderFile.isFramework(owner);
      }
      current = next;
    }
    return false;
  }
}

/// Whether a code awaits, the closures that run later left out.
final class _Awaits extends RecursiveAstVisitor<void> {
  bool isFound = false;

  /// Whether [node] awaits.
  static bool isIn(AstNode node) {
    final awaits = _Awaits();
    node.accept(awaits);
    return awaits.isFound;
  }

  @override
  void visitAwaitExpression(AwaitExpression node) {
    isFound = true;
  }

  @override
  void visitForStatement(ForStatement node) {
    if (node.awaitKeyword != null) {
      isFound = true;
    }
    super.visitForStatement(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (NotifyFlow.runsOnTheSpot(node)) {
      super.visitFunctionExpression(node);
    }
  }
}

/// The closures of a member that run later, nested ones included.
final class _LaterClosures extends RecursiveAstVisitor<void> {
  final List<FunctionBody> found = <FunctionBody>[];

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (!NotifyFlow.runsOnTheSpot(node)) {
      found.add(node.body);
    }
    super.visitFunctionExpression(node);
  }

  @override
  void visitFunctionDeclarationStatement(FunctionDeclarationStatement node) {
    found.add(node.functionDeclaration.functionExpression.body);
    node.functionDeclaration.functionExpression.body.accept(this);
  }
}
