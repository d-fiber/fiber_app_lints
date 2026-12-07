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
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/ast/this_prefix.dart';
import 'package:fiber_app_lints/src/analysis/notifier/enclosing_provider_notifier.dart';
import 'package:fiber_app_lints/src/analysis/notifier/listener_registration.dart';
import 'package:fiber_app_lints/src/analysis/notifier/removed_listeners.dart';

/// An opt-in lint on a listener that a `ProviderNotifier` adds and never
/// removes in `dispose()`.
///
/// The listened object keeps the notifier in memory and keeps calling it
/// after its page is closed.
///
/// Bad:
///
/// ```dart
/// ProviderClock(this.zone) : super(ClockState()) {
///   zone.addListener(_onZone);
/// }
/// ```
///
/// Good:
///
/// ```dart
/// @override
/// void dispose() {
///   zone.removeListener(_onZone);
///   super.dispose();
/// }
/// ```
///
/// The removal must be written like the addition, same object and same
/// callback. A closure can never be removed, so `zone.addListener(() {...})`
/// is always reported.
final class UnremovedListener extends AnalysisRule {
  /// The diagnostic: `{0}` is the listened object, `{1}` the callback
  /// (`...` for a closure).
  static const LintCode code = LintCode(
    'unremoved_listener',
    "This listener is never removed: '{0}' keeps calling (and holding) this "
        'notifier after it is disposed.',
    correctionMessage: "Call '{0}.removeListener({1})' in dispose().",
  );

  /// The rule, as the plugin registers it.
  UnremovedListener()
    : super(
        name: 'unremoved_listener',
        description:
            'Listeners added by a ProviderNotifier should be removed in '
            'dispose().',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

/// Reports the nodes that break [UnremovedListener].
final class _Visitor extends SimpleAstVisitor<void> {
  final UnremovedListener rule;

  /// The listeners removed in `dispose()`, per notifier, so that a notifier
  /// with several `addListener` calls is read once.
  final Expando<Set<ListenerRegistration>> _removalsByDeclaration = Expando();

  _Visitor(this.rule);

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != 'addListener') return;
    final target = node.realTarget;
    if (target == null || target is ThisExpression) return;
    if (!_canRemoveListener(target.staticType)) return;
    final arguments = node.argumentList.arguments;
    if (arguments.length != 1) return;
    final callback = arguments.single;
    final declaration = enclosingProviderNotifier(node);
    if (declaration == null) return;

    if (callback is FunctionExpression) {
      rule.reportAtNode(
        node,
        arguments: [withoutThisPrefix(target.toSource()), '...'],
      );
      return;
    }
    final added = ListenerRegistration.of(target: target, callback: callback);
    if (_removals(declaration).contains(added)) return;
    rule.reportAtNode(node, arguments: [added.target, added.callback]);
  }

  /// The listeners removed in the `dispose()` of [declaration], computed on
  /// the first call for it.
  Set<ListenerRegistration> _removals(Declaration declaration) =>
      _removalsByDeclaration[declaration] ??= listenersRemovedInDispose(
        declaration,
      );
}

/// Whether [type] declares a `removeListener` method.
bool _canRemoveListener(DartType? type) =>
    type is InterfaceType &&
    type.lookUpMethod('removeListener', type.element.library) != null;
