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
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import 'package:fiber_app_lints/src/analysis/ast/closures.dart';
import 'package:fiber_app_lints/src/analysis/ast/named_arguments.dart';
import 'package:fiber_app_lints/src/analysis/reads/read_scan.dart';
import 'package:fiber_app_lints/src/analysis/types/provider_declarations.dart';

/// A warning on state read in the builder of `Provider`, `Provider.value` or
/// `ProviderMulti2` to `ProviderMulti6`, outside a `ProviderBuilder`.
///
/// Those builders run only once, so the value on screen never updates.
///
/// Bad:
///
/// ```dart
/// Provider(
///   create: (_) => ProviderServer(),
///   builder: (context, provider, child) =>
///       Text('${provider.state.restarts}'),
/// );
/// ```
///
/// Good: read it inside a `ProviderBuilder`, which follows the notifier.
///
/// ```dart
/// ProviderBuilder<ProviderServer>(
///   select: (p) => p.state.restarts,
///   builder: (p) => Text('${p.state.restarts}'),
/// );
/// ```
///
/// Reads that cannot go stale stay silent: `final` fields, callbacks that
/// run later (`onPressed`, dialogs, routes), streams, futures and
/// listenables. A value meant to be read once belongs in a `final` field
/// of the provider, set when it is created, which this rule never reports.
final class StaleProviderRead extends AnalysisRule {
  /// The diagnostic: `{0}` is the read, `{1}` the widget.
  static const LintCode code = LintCode(
    'stale_provider_read',
    "'{0}' is read in {1}.builder, which is built only once: the UI "
        'will not update when it changes.',
    correctionMessage:
        'Read it in the builder of a ProviderBuilder whose select returns it, '
        'or, for a value read once, keep it in a final field of the provider.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  StaleProviderRead()
    : super(
        name: 'stale_provider_read',
        description:
            'Reading mutable notifier state in the once-built builder of '
            'Provider / ProviderMultiN freezes the value on screen.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

/// Adds to [notifiers] the local variables that hold one of them, such as
/// `final p = provider;`: a read through `p` is a read of the notifier.
final class _Aliases extends RecursiveAstVisitor<void> {
  final Set<Element> notifiers;

  _Aliases(this.notifiers);

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final value = node.initializer?.unParenthesized;
    final element = node.declaredFragment?.element;
    if (value is SimpleIdentifier && notifiers.contains(value.element) && element != null) {
      notifiers.add(element);
    }
    super.visitVariableDeclaration(node);
  }
}

/// Reports the nodes that break [StaleProviderRead].
final class _Visitor extends SimpleAstVisitor<void> {
  final StaleProviderRead rule;

  _Visitor(this.rule);

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final scope = createdProviderClass(node);
    if (scope == null || !scope.isScope) return;
    final builder = namedArgumentValue(node: node, name: 'builder');
    if (builder is! FunctionExpression) return;
    final notifiers = <Element>{
      for (var index = 1; index <= scope.scopeNotifierCount; index++) ?closureParameter(closure: builder, index: index),
    };
    if (notifiers.isEmpty) return;
    builder.body.accept(_Aliases(notifiers));

    final scan = scanReads(body: builder.body, isNotifier: (identifier) => notifiers.contains(identifier.element));
    for (final path in scan.paths) {
      if (path.isStableValue) continue;
      rule.reportAtNode(path.node, arguments: [path.node.toSource(), scope.className]);
    }
    for (final call in scan.calls) {
      rule.reportAtNode(call, arguments: [call.toSource(), scope.className]);
    }
  }
}
