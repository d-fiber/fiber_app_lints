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
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/consumers/scope_consumer.dart';
import 'package:fiber_app_lints/src/analysis/mutability/mutable_members.dart';
import 'package:fiber_app_lints/src/analysis/reads/read_path.dart';
import 'package:fiber_app_lints/src/analysis/select/inferred_select.dart';
import 'package:fiber_app_lints/src/analysis/select/select_issue.dart';
import 'package:fiber_app_lints/src/analysis/types/provider_declarations.dart';

/// A suggestion to add a `select` to a `ProviderBuilder`,
/// `ProviderBuilder.child` or `ProviderPaint` whose builder only reads a few
/// values.
///
/// Without `select`, the widget rebuilds on every `notifyListeners()`, even
/// when what it shows did not change.
///
/// Before:
///
/// ```dart
/// ProviderBuilder<ProviderChat>(builder: (p) => Text(p.error ?? ''));
/// ```
///
/// After, as the quick fix writes it:
///
/// ```dart
/// ProviderBuilder<ProviderChat>(
///   select: (p) => p.error,
///   builder: (p) => Text(p.error ?? ''),
/// );
/// ```
///
/// It is only suggested when the `select` can be written safely and would
/// skip some rebuilds. The same fix is offered as an assist on any consumer
/// without `select`.
final class PreferProviderSelect extends AnalysisRule {
  /// The diagnostic: `{0}` is the select body, `{1}` its parameter, `{2}`
  /// the widget, `{3}` `rebuilds` or `repaints`, `{4}` `builder` or
  /// `painter`.
  static const LintCode code = LintCode(
    'prefer_provider_select',
    'This {2} {3} on every notifyListeners(), but its {4} only reads {0}.',
    correctionMessage:
        "Add 'select: ({1}) => {0}' so it {3} only when these values "
        'change.',
  );

  /// The rule, as the plugin registers it.
  PreferProviderSelect()
    : super(
        name: 'prefer_provider_select',
        description:
            'Suggest a select for a ProviderBuilder / ProviderPaint whose '
            'builder only reads specific fields.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

/// Reports the nodes that break [PreferProviderSelect].
final class _Visitor extends SimpleAstVisitor<void> {
  final PreferProviderSelect rule;

  _Visitor(this.rule);

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final consumer = ScopeConsumer.of(node);
    if (consumer == null || consumer.select != null) return;
    final select = inferSelect(consumer);
    if (select == null) return;
    if (select.paths.any(
      (path) => SelectIssue.of(path.node.staticType) != null,
    )) {
      return;
    }
    if (!_filtersRebuilds(consumer: node, paths: select.paths)) return;
    rule.reportAtNode(
      node.constructorName,
      arguments: [
        select.expression,
        select.parameterName,
        consumer.kind.widget.className,
        consumer.kind.updates,
        consumer.kind.callbackName,
      ],
    );
  }
}

/// Whether selecting [paths] skips some rebuilds: a path reads part of a
/// value, or the notifier exposes other mutable members.
bool _filtersRebuilds({
  required InstanceCreationExpression consumer,
  required List<ReadPath> paths,
}) {
  if (paths.any((path) => path.segments.length > 1)) return true;
  final type = scopeTypeArgument(consumer);
  if (type == null) return true;
  final read = {for (final path in paths) path.segments.first};
  return mutableMembers(type).any((name) => !read.contains(name));
}
