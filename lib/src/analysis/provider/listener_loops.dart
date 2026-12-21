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
import 'package:fiber_app_lints/src/analysis/provider/notify_flow.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_members.dart';

/// A listener of a provider that its own writes call again: it writes the
/// source it listens to, or a source whose listener writes its own back.
final class ListenerLoop {
  /// Where the listener is added: the `listen`, `addListener` or
  /// `listenTo` call.
  final MethodInvocation registration;

  /// The sources of the loop, from the one the listener writes back to its
  /// own: `['_cart.lines']` when it writes what it listens to.
  final List<String> sources;

  /// The loop of the listener added at [registration].
  const ListenerLoop({required this.registration, required this.sources});
}

/// The listeners of a provider, what each one always writes, and the loops
/// they make.
///
/// A listener runs each time its source changes. When it writes that
/// source on every call, each of its writes calls it again: an endless
/// loop, or at best a cascade of calls that ends only when the value stops
/// changing. Two listeners that always write each other's source do the
/// same. A write behind a condition, such as `if (text != upper)`, is the
/// way to stop such a cascade and is not counted.
///
/// ```dart
/// _cart.lines.stream.listen(_onLines).store(this); // listens to _cart.lines
///
/// void _onLines(List<CartLine> lines) {
///   _cart.lines.value = lines.where((line) => line.quantity > 0).toList(); // writes it
/// }
/// ```
///
/// The sources are read on the fields of the provider and of its state:
/// what a method of a service writes inside the service is not seen.
final class ListenerLoops {
  /// The source of a listener added to the provider itself.
  static const String self = 'this';

  /// The methods of a list, a map, an observable or a controller that write
  /// it.
  static const List<String> writes = <String>[
    'add',
    'addAll',
    'clear',
    'emit',
    'insert',
    'insertAll',
    'modify',
    'refresh',
    'remove',
    'removeAt',
    'removeLast',
    'removeWhere',
    'reset',
    'retainWhere',
    'sort',
    'toggle',
    'update',
    'updateAt',
  ];

  /// The methods of a stream that give a stream of the same source.
  static const List<String> _streamSteps = <String>[
    'distinct',
    'map',
    'where',
    'skip',
    'skipWhile',
    'take',
    'takeWhile',
    'asBroadcastStream',
    'handleError',
  ];

  final ProviderMembers _members;
  final NotifyFlow _flow;
  final Map<Element, List<String>> _written = <Element, List<String>>{};

  ListenerLoops._(this._members) : _flow = NotifyFlow.of(_members);

  /// The loops of the listeners of the provider of [members], one per
  /// loop, on the first listener of the loop in the file.
  static List<ListenerLoop> of(ProviderMembers members) => ListenerLoops._(members)._loops();

  List<ListenerLoop> _loops() {
    final finder = _Registrations();
    _members.provider.declaration.accept(finder);
    final listeners = <_Listener>[];
    for (final call in finder.found) {
      final listener = _listenerOf(call);
      if (listener != null) {
        listeners.add(listener);
      }
    }
    final loops = <ListenerLoop>[];
    final reported = <_Listener>[];
    for (final listener in listeners) {
      if (reported.contains(listener)) continue;
      final path = _pathBack(from: listener, listeners: listeners, visited: <_Listener>[]);
      if (path == null) continue;
      reported.addAll(path);
      loops.add(ListenerLoop(registration: listener.call, sources: <String>[for (final step in path) step.source]));
    }
    return loops;
  }

  /// The listeners from [from] back to it, each one writing the source of
  /// the next, or `null` when its writes never come back to it.
  List<_Listener>? _pathBack({
    required _Listener from,
    required List<_Listener> listeners,
    required List<_Listener> visited,
    _Listener? at,
  }) {
    final current = at ?? from;
    for (final next in listeners) {
      if (!current.writes.contains(next.source)) continue;
      if (identical(next, from)) return <_Listener>[current];
      if (visited.contains(next)) continue;
      visited.add(next);
      final rest = _pathBack(from: from, listeners: listeners, visited: visited, at: next);
      if (rest != null) return <_Listener>[current, ...rest];
    }
    return null;
  }

  _Listener? _listenerOf(MethodInvocation call) {
    final name = call.methodName.name;
    final arguments = call.argumentList.arguments;
    String? key;
    Expression? handler;
    if (name == 'listenTo') {
      for (final argument in arguments) {
        final label = argument is NamedArgument ? argument.name.lexeme : null;
        if (label == 'source') {
          key = keyOf(argument.argumentExpression);
        } else if (label == 'onChange') {
          handler = argument.argumentExpression;
        }
      }
    } else {
      final target = call.realTarget;
      final source = name == 'listen' ? _streamSourceOf(target) : target;
      key = name == 'addListener' && target == null ? self : (source == null ? null : keyOf(source));
      handler = arguments.isEmpty ? null : arguments.first.argumentExpression;
    }
    final body = _bodyOf(handler);
    if (key == null || body == null) return null;
    return _Listener(
      call: call,
      source: key,
      writes: _writesOf(body, visited: <Element>[]),
    );
  }

  /// The source of the stream [target] gives: `_cart.lines` for
  /// `_cart.lines.stream.distinct()`.
  static Expression? _streamSourceOf(Expression? target) {
    var current = target;
    while (current is MethodInvocation && _streamSteps.contains(current.methodName.name)) {
      current = current.realTarget;
    }
    final name = switch (current) {
      PropertyAccess() => current.propertyName.name,
      PrefixedIdentifier() => current.identifier.name,
      _ => null,
    };
    if (name != 'stream' && name != 'changes') return null;
    return switch (current) {
      PropertyAccess() => current.realTarget,
      PrefixedIdentifier() => current.prefix,
      _ => null,
    };
  }

  FunctionBody? _bodyOf(Expression? handler) {
    if (handler is FunctionExpression) return handler.body;
    final element = switch (handler) {
      SimpleIdentifier() => handler.element?.baseElement,
      PropertyAccess(:final target) when target is ThisExpression => handler.propertyName.element?.baseElement,
      _ => null,
    };
    return element == null ? null : _members.bodies[element];
  }

  /// The sources [body] writes on every call, itself or through the
  /// members of the file it always calls.
  List<String> _writesOf(FunctionBody body, {required List<Element> visited}) {
    final finder = _Writes(this, visited: visited);
    body.accept(finder);
    return finder.found;
  }

  List<String> _writesOfMember(Element member, {required List<Element> visited}) {
    final known = _written[member];
    if (known != null) return known;
    if (visited.contains(member)) return const <String>[];
    final body = _members.bodies[member];
    if (body == null) return const <String>[];
    return _written[member] = _writesOf(body, visited: <Element>[...visited, member]);
  }

  /// The source [expression] names, `_cart.lines` for `this._cart.lines`,
  /// when it is a chain of fields or getters, or `this`; `null` for a
  /// local, a call or anything else.
  static String? keyOf(Expression expression) {
    if (expression is ThisExpression) return self;
    final names = <String>[];
    Expression? current = expression;
    while (current != null) {
      switch (current) {
        case SimpleIdentifier():
          final element = current.element;
          if (element is! PropertyAccessorElement && element is! FieldElement && element is! InterfaceElement) {
            return null;
          }
          names.insert(0, current.name);
          current = null;
        case PrefixedIdentifier():
          if (current.identifier.element is! PropertyAccessorElement) return null;
          names.insert(0, current.identifier.name);
          current = current.prefix;
        case PropertyAccess():
          if (current.propertyName.element is! PropertyAccessorElement) return null;
          names.insert(0, current.propertyName.name);
          final target = current.realTarget;
          current = target is ThisExpression ? null : target;
        case ParenthesizedExpression():
          current = current.expression;
        default:
          return null;
      }
    }
    return names.join('.');
  }
}

/// A listener: where it is added, what it listens to, what it writes.
final class _Listener {
  final MethodInvocation call;
  final String source;
  final List<String> writes;

  const _Listener({required this.call, required this.source, required this.writes});
}

/// The calls that add a listener in a provider.
final class _Registrations extends RecursiveAstVisitor<void> {
  final List<MethodInvocation> found = <MethodInvocation>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    if (name == 'listen' || name == 'addListener' || name == 'listenTo') {
      found.add(node);
    }
    super.visitMethodInvocation(node);
  }
}

/// The sources a body writes on every call.
final class _Writes extends RecursiveAstVisitor<void> {
  final ListenerLoops loops;
  final List<Element> visited;
  final List<String> found = <String>[];

  _Writes(this.loops, {required this.visited});

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (_isCalledAtOnce(node)) {
      super.visitFunctionExpression(node);
    }
  }

  /// Whether [closure] is called where it is written, such as
  /// `(() => _count.value = 0)()`.
  static bool _isCalledAtOnce(FunctionExpression closure) {
    var parent = closure.parent;
    while (parent is ParenthesizedExpression) {
      parent = parent.parent;
    }
    return parent is FunctionExpressionInvocation;
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    super.visitAssignmentExpression(node);
    if (!_isAlways(node)) return;
    final callee = loops._members.calleeOf(node);
    if (callee != null) {
      _addAll(loops._writesOfMember(callee, visited: visited));
    }
    final target = switch (node.leftHandSide) {
      PropertyAccess(:final realTarget) => realTarget,
      PrefixedIdentifier(:final prefix) => prefix,
      IndexExpression(:final realTarget) => realTarget,
      _ => null,
    };
    _add(target == null ? null : ListenerLoops.keyOf(target));
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);
    if (!_isAlways(node)) return;
    if (ProviderMembers.isNotify(node) || loops._flow.alwaysNotifies(node)) {
      _add(ListenerLoops.self);
    }
    final callee = loops._members.calleeOf(node);
    if (callee != null) {
      _addAll(loops._writesOfMember(callee, visited: visited));
    }
    final target = node.realTarget;
    if (target != null && ListenerLoops.writes.contains(node.methodName.name)) {
      _add(ListenerLoops.keyOf(target));
    }
  }

  void _add(String? key) {
    if (key != null && !found.contains(key)) {
      found.add(key);
    }
  }

  void _addAll(List<String> keys) => keys.forEach(_add);

  /// Whether [node] runs on every call of its body: in no branch, loop or
  /// `catch`, and after no statement that can leave the body.
  static bool _isAlways(AstNode node) {
    AstNode child = node;
    for (var parent = node.parent; parent != null && parent is! FunctionBody; parent = parent.parent) {
      switch (parent) {
        case IfStatement() || SwitchStatement() || SwitchExpression() || ForStatement() || WhileStatement():
          if (!(parent is IfStatement && parent.expression == child)) return false;
        case DoStatement() || TryStatement() || CatchClause() || ConditionalExpression() || IfElement() || ForElement():
          return false;
        case BinaryExpression() when _isShortCircuit(parent.operator.type) && parent.rightOperand == child:
          return false;
        case MethodInvocation() when parent.isNullAware && parent.target != child:
          return false;
        case CascadeExpression() when parent.isNullAware && parent.target != child:
          return false;
        case FunctionExpression() when !_isCalledAtOnce(parent):
          return false;
        case Block():
          for (final statement in parent.statements) {
            if (identical(statement, child)) break;
            if (_Exits.isIn(statement)) return false;
          }
        default:
      }
      child = parent;
    }
    return true;
  }

  static bool _isShortCircuit(TokenType type) =>
      type == TokenType.AMPERSAND_AMPERSAND || type == TokenType.BAR_BAR || type == TokenType.QUESTION_QUESTION;
}

/// Whether a statement can leave its body: a `return`, a `throw`, a
/// `break` or a `continue`, the closures inside it left out.
final class _Exits extends RecursiveAstVisitor<void> {
  bool isFound = false;

  static bool isIn(AstNode node) {
    final exits = _Exits();
    node.accept(exits);
    return exits.isFound;
  }

  @override
  void visitReturnStatement(ReturnStatement node) => isFound = true;

  @override
  void visitThrowExpression(ThrowExpression node) => isFound = true;

  @override
  void visitRethrowExpression(RethrowExpression node) => isFound = true;

  @override
  void visitBreakStatement(BreakStatement node) => isFound = true;

  @override
  void visitContinueStatement(ContinueStatement node) => isFound = true;

  @override
  void visitFunctionExpression(FunctionExpression node) {}
}
