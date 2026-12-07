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
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_app_lints/src/analysis/types/type_predicates.dart';

/// Widgets whose builder closures run again on their own, when a notifier,
/// a stream, a future or an animation changes. Reads inside those closures
/// are not built once.
const _reactiveBuilders = {
  'ProviderBuilder',
  'ProviderPaint',
  'ProviderOpacity',
  'Consumer',
  'Consumer2',
  'Consumer3',
  'Selector',
  'Selector2',
  'Selector3',
  'ListenableBuilder',
  'AnimatedBuilder',
  'ValueListenableBuilder',
  'StreamBuilder',
  'FutureBuilder',
};

/// Constructors whose widget-returning closures are called later, when a
/// menu opens or a route is pushed, not while the surrounding widget
/// builds: they read fresh values.
const _deferredBuilders = {
  'PopupMenuButton',
  'MaterialPageRoute',
  'CupertinoPageRoute',
  'PageRouteBuilder',
  'DialogRoute',
  'ModalBottomSheetRoute',
  'OverlayEntry',
};

/// Functions whose widget-returning closures run later, when the dialog,
/// sheet or menu is shown.
const _deferredFunctions = {
  'showDialog',
  'showGeneralDialog',
  'showAdaptiveDialog',
  'showCupertinoDialog',
  'showCupertinoModalPopup',
  'showModalBottomSheet',
  'showBottomSheet',
  'showMenu',
  'showSearch',
  'showDatePicker',
  'showTimePicker',
};

/// Whether the closure [node] runs while the surrounding widget builds: it
/// returns widgets and is not given to a widget that rebuilds on its own or
/// to a route, menu or dialog.
///
/// A closure called on the spot is too, whatever it returns: one invoked
/// right away (`(() => p.state.title)()`), and one given to a method of a
/// collection, such as `where`, `map` or `any`, which calls it while the
/// widget builds.
bool runsAtBuildTime(FunctionExpression node) {
  if (node.parent is FunctionExpressionInvocation ||
      _isGivenToACollection(node)) {
    return true;
  }
  final type = node.staticType;
  if (type is! FunctionType || !isWidgetLike(type.returnType)) return false;
  final callee = _calleeOf(node);
  return !_reactiveBuilders.contains(callee) &&
      !_deferredBuilders.contains(callee) &&
      !_deferredFunctions.contains(callee);
}

/// Whether [closure] is given to a method of a `List`, a `Set`, a `Map` or
/// an `Iterable`, which runs it before returning: `items.where((i) => ...)`.
bool _isGivenToACollection(FunctionExpression closure) {
  var argument = closure.parent;
  if (argument is NamedArgument) argument = argument.parent;
  final call = argument?.parent;
  return argument is ArgumentList &&
      call is MethodInvocation &&
      isCollectionType(call.realTarget?.staticType);
}

/// The name of the class or function that [closure] is passed to as an
/// argument, or null.
String? _calleeOf(FunctionExpression closure) {
  var argument = closure.parent;
  if (argument is NamedArgument) argument = argument.parent;
  if (argument is! ArgumentList) return null;
  return switch (argument.parent) {
    InstanceCreationExpression(:final constructorName) =>
      constructorName.type.name.lexeme,
    MethodInvocation(:final methodName) => methodName.name,
    _ => null,
  };
}
