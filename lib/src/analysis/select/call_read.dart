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
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_app_lints/src/analysis/reads/read_path.dart';
import 'package:fiber_app_lints/src/analysis/reads/read_scan.dart';
import 'package:fiber_app_lints/src/analysis/select/select_issue.dart';
import 'package:fiber_app_lints/src/analysis/types/type_predicates.dart';

/// A method of the app called on the notifier, or on a value it holds,
/// whose result the widget shows: `p.format()` or `p.state.label()`.
///
/// What the method gives depends on the state, like a getter, so a
/// `select` that does not return it lets the widget show an old value.
///
/// ```dart
/// select: (p) => p.isBusy,
/// builder: (p) => Text(p.format()), // p.format() is a CallRead
/// ```
final class CallRead {
  /// The identifier that refers to the notifier (`p`).
  final SimpleIdentifier root;

  /// The call (`p.state.label()`).
  final MethodInvocation node;

  /// The getter chain the method is called on (`p.state`), or null when it
  /// is called on the notifier itself.
  final ReadPath? receiver;

  /// Whether a `select` can write this call: none of its arguments is a
  /// value declared in the closure, such as the `index` of an
  /// `itemBuilder`.
  final bool isWritable;

  /// The call [node], made from [root], on [receiver].
  const CallRead({required this.root, required this.node, this.receiver, this.isWritable = true});

  /// The call without the name of the notifier (`.state.label()`): two
  /// calls with the same key read the same value, whatever the name of the
  /// parameter.
  String get key => node.toSource().substring(root.name.length);

  /// The same call made from [name]: `provider.state.label()`.
  String rootedAt(String name) => name + key;

  /// Whether the method reads one entry of a list or a map of [receiver],
  /// as its name says: `labelAt(index)`, `errorOf(field)`.
  bool get isEntryRead {
    final name = node.methodName.name;
    return receiver != null && (_endsWithWord(name: name, word: 'At') || _endsWithWord(name: name, word: 'Of'));
  }

  /// Whether [path], returned by a `select`, covers this call because the
  /// call reads one of its entries: `p.state.labels` or `p.state.count`
  /// covers `p.state.labelAt(index)`.
  ///
  /// The list (or its count) is a member of the [receiver] of the call.
  bool isEntryOf(ReadPath path) {
    final receiver = this.receiver;
    if (receiver == null || !isEntryRead) return false;
    if (path.segments.length != receiver.segments.length + 1 || !receiver.covers(path)) return false;
    return _isListOrCount(name: path.segments.last, type: path.node.staticType);
  }

  /// The list, the map or the count of [receiver] that a `select` returns
  /// to cover this call, rooted at [name] (`p.state.count`), or null when
  /// the receiver has none.
  String? entriesRootedAt(String name) {
    final receiver = this.receiver;
    final type = receiver?.node.staticType;
    if (receiver == null || type is! InterfaceType || !isEntryRead) return null;
    final getters = [
      for (final getter in type.element.getters)
        if (!getter.isStatic) getter,
    ];
    for (final getter in getters) {
      final getterName = getter.name;
      if (getterName != null && getter.returnType.isDartCoreInt && _isCountName(getterName)) {
        return '${receiver.rootedAt(name)}.$getterName';
      }
    }
    for (final getter in getters) {
      final getterName = getter.name;
      if (getterName != null && !getterName.startsWith('_') && isCollectionType(getter.returnType)) {
        return '${receiver.rootedAt(name)}.$getterName';
      }
    }
    return null;
  }
}

/// Whether [name] ends with [word] as a word of its own: `labelAt`, not
/// `format`.
bool _endsWithWord({required String name, required String word}) => name.length > word.length && name.endsWith(word);

/// Whether a value named [name] of [type] lists the entries of a value: a
/// list or a map, or their count.
bool _isListOrCount({required String name, required DartType? type}) {
  if (isCollectionType(type)) return true;
  return type != null && type.isDartCoreInt && _isCountName(name);
}

/// Whether [name] names a count: `count`, `length`, `itemCount`.
bool _isCountName(String name) => name == 'count' || name == 'length' || name.endsWith('Count');

/// Whether [path] is only read to call a method of the app on it, and a
/// `select` cannot return it: `p.state` in `p.state.labelAt(index)`, where
/// the state is a mutable object.
///
/// The call is then compared, not the chain: a `select` that returns
/// `p.state.labelAt(index)` covers that call, not `p.state.priceAt(index)`.
bool isCallReceiver(ReadPath path) {
  if (path.isStableValue || SelectIssue.of(path.node.staticType) == null) return false;
  final call = _callOn(path.node);
  return call != null && _isAppMethod(call);
}

/// The methods that act on the notifier or follow it: they read no value.
const Set<String> _actions = <String>{'addListener', 'dispose', 'notifyListeners', 'removeListener'};

/// The calls of [scan] whose result is a value of the app that the widget
/// shows: the methods called on the notifier, and those called on a chain
/// that a `select` does not need on its own, such as `p.state.label()`.
///
/// A call that takes a value declared in [closure], such as the `index` of
/// an `itemBuilder`, cannot be written in a `select` and is left out, unless
/// it is made on a chain that [isCallReceiver] accepts: it is then kept, not
/// writable, so that a `select` that returns the list it reads covers it.
List<CallRead> callReads({required ReadScan scan, required FunctionExpression closure}) {
  final locals = _Declared();
  closure.accept(locals);
  final calls = <CallRead>[];
  for (final call in scan.calls) {
    final root = call.target;
    if (root is SimpleIdentifier && _isRead(call: call, locals: locals.elements)) {
      calls.add(CallRead(root: root, node: call));
    }
  }
  for (final path in scan.paths) {
    if (path.isStableValue) {
      final call = _callOn(path.node);
      if (call != null && _isRead(call: call, locals: locals.elements)) {
        calls.add(CallRead(root: path.root, node: call, receiver: path));
      }
    } else if (isCallReceiver(path)) {
      final call = _callOn(path.node)!;
      calls.add(
        CallRead(
          root: path.root,
          node: call,
          receiver: path,
          isWritable: !_usesAny(call: call, elements: locals.elements),
        ),
      );
    }
  }
  calls.sort((a, b) => a.node.offset.compareTo(b.node.offset));
  return calls;
}

/// The call made on [target], through the `!` and the parentheses around
/// it, or null.
MethodInvocation? _callOn(Expression target) {
  AstNode carrier = target;
  while (true) {
    final parent = carrier.parent;
    if ((parent is PostfixExpression && parent.operator.lexeme == '!') || parent is ParenthesizedExpression) {
      carrier = parent!;
    } else if (parent is MethodInvocation && parent.target == carrier && !parent.isCascaded) {
      return parent;
    } else {
      return null;
    }
  }
}

/// Whether [call] reads a value of the app, with arguments that a `select`
/// can write: none of them uses one of [locals].
bool _isRead({required MethodInvocation call, required Set<Element> locals}) =>
    _isAppMethod(call) && !_usesAny(call: call, elements: locals);

/// Whether [call] is a method of the app that gives a value.
bool _isAppMethod(MethodInvocation call) {
  final method = call.methodName.element;
  final type = call.staticType;
  return method != null &&
      !_actions.contains(call.methodName.name) &&
      !(method.library?.uri.isScheme('dart') ?? true) &&
      type != null &&
      type is! VoidType &&
      !type.isDartAsyncFutureOr &&
      !isListenableType(type);
}

/// Whether the arguments of [call] use one of [elements].
bool _usesAny({required MethodInvocation call, required Set<Element> elements}) {
  final uses = _Uses();
  call.argumentList.accept(uses);
  return uses.elements.any(elements.contains);
}

/// The variables and parameters declared in a closure.
final class _Declared extends RecursiveAstVisitor<void> {
  final Set<Element> elements = <Element>{};

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    _add(node.declaredFragment?.element);
    super.visitVariableDeclaration(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    for (final parameter in node.parameters?.parameters ?? const <FormalParameter>[]) {
      _add(parameter.declaredFragment?.element);
    }
    super.visitFunctionExpression(node);
  }

  @override
  void visitDeclaredIdentifier(DeclaredIdentifier node) {
    _add(node.declaredFragment?.element);
    super.visitDeclaredIdentifier(node);
  }

  @override
  void visitDeclaredVariablePattern(DeclaredVariablePattern node) {
    _add(node.declaredFragment?.element);
    super.visitDeclaredVariablePattern(node);
  }

  void _add(Element? element) {
    if (element != null) {
      elements.add(element);
    }
  }
}

/// The elements an expression reads.
final class _Uses extends RecursiveAstVisitor<void> {
  final Set<Element> elements = <Element>{};

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    if (element != null) {
      elements.add(element);
    }
  }
}
