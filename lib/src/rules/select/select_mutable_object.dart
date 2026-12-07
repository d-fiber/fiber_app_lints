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
import 'package:fiber_app_lints/src/analysis/ast/closures.dart';
import 'package:fiber_app_lints/src/analysis/consumers/scope_consumer.dart';
import 'package:fiber_app_lints/src/analysis/select/select_issue.dart';

/// A warning on a `select` that returns a value it cannot compare with the
/// previous one.
///
/// - A record is never equal to the previous one, so the widget rebuilds on
///   every notify, as if there were no `select`.
/// - A mutable object of the app (a class with a non-final field or a
///   setter), a `Listenable`, or a collection of them, is the same instance
///   after a change, so the widget never rebuilds.
///
/// Bad:
///
/// ```dart
/// select: (p) => (p.state.a, p.state.b),
/// select: (p) => p.state.owner,
/// ```
///
/// Good: select the values the builder shows, several of them in a list.
///
/// ```dart
/// select: (p) => [p.state.a, p.state.b],
/// select: (p) => p.state.owner.name,
/// ```
///
/// Primitives, enums, `String`, `DateTime`, `Duration`, collections of
/// those, immutable classes and `Versioned` values are fine. The quick fix
/// turns a record into a list.
final class SelectMutableObject extends AnalysisRule {
  /// The diagnostic: `{0}` is the returned value, `{1}` the reason, `{2}`
  /// the correction.
  static const LintCode code = LintCode(
    'select_mutable_object',
    "select returns '{0}': {1}.",
    correctionMessage: '{2}',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  SelectMutableObject()
    : super(
        name: 'select_mutable_object',
        description:
            'The select of ProviderBuilder / ProviderPaint returns a record '
            '(always changed) or a mutable object (never changed).',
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

/// Reports the nodes that break [SelectMutableObject].
final class _Visitor extends SimpleAstVisitor<void> {
  final SelectMutableObject rule;

  _Visitor(this.rule);

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final select = ScopeConsumer.of(node)?.select;
    if (select is! FunctionExpression) return;
    for (final returned in returnedExpressions(select)) {
      _check(returned.unParenthesized);
    }
  }

  /// Reports [value] when it does not work as a selection, looking into
  /// the elements of a list, set or map literal.
  void _check(Expression value) {
    switch (value) {
      case ListLiteral(:final elements) || SetOrMapLiteral(:final elements):
        elements.forEach(_checkElement);
      case RecordLiteral():
        _report(value: value, issue: RecordLiteralSelectIssue(value));
      default:
        if (SelectIssue.of(value.staticType) case final issue?) {
          _report(value: value, issue: issue);
        }
    }
  }

  /// Reports what [element] of a collection literal puts in the selection:
  /// an expression, the key and the value of a map entry, the branches of
  /// an `if`, the body of a `for` and the elements of a spread collection.
  void _checkElement(CollectionElement element) {
    switch (element) {
      case Expression():
        _check(element.unParenthesized);
      case MapLiteralEntry(:final key, :final value):
        _check(key.unParenthesized);
        _check(value.unParenthesized);
      case IfElement(:final thenElement, :final elseElement):
        _checkElement(thenElement);
        if (elseElement != null) _checkElement(elseElement);
      case ForElement(:final body):
        _checkElement(body);
      case SpreadElement(:final expression):
        if (SelectIssue.of(expression.staticType) case final issue?) {
          _report(value: expression, issue: issue);
        }
      default:
        break;
    }
  }

  /// Reports that the selected [value] has [issue].
  void _report({required Expression value, required SelectIssue issue}) {
    rule.reportAtNode(
      value,
      arguments: [value.toSource(), issue.reason, issue.correctionFor(value)],
    );
  }
}
