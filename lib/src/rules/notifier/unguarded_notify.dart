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
import 'package:fiber_app_lints/src/analysis/notifier/unguarded_setter.dart';

/// An opt-in lint on a setter that notifies its listeners even when the
/// value did not change.
///
/// Each useless notify rebuilds every `ProviderBuilder` without `select`, and
/// shows up as wasted work in the DevTools extension.
///
/// Bad:
///
/// ```dart
/// set title(String value) {
///   _title = value;
///   notifyListeners();
/// }
/// ```
///
/// Good, as the quick fix writes it:
///
/// ```dart
/// set title(String value) {
///   if (_title == value) return;
///   _title = value;
///   notifyListeners();
/// }
/// ```
final class UnguardedNotify extends AnalysisRule {
  /// The diagnostic: `{0}` is the assigned field, `{1}` the parameter.
  static const LintCode code = LintCode(
    'unguarded_notify',
    'This setter calls notifyListeners() even when the value did not change.',
    correctionMessage: "Add 'if ({0} == {1}) return;' first.",
  );

  /// The rule, as the plugin registers it.
  UnguardedNotify()
    : super(
        name: 'unguarded_notify',
        description:
            'Setters of a ChangeNotifier should not notify when the value '
            'did not change.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addMethodDeclaration(this, _Visitor(this));
  }
}

/// Reports the nodes that break [UnguardedNotify].
final class _Visitor extends SimpleAstVisitor<void> {
  final UnguardedNotify rule;

  _Visitor(this.rule);

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final setter = UnguardedSetter.of(node);
    if (setter == null) return;
    rule.reportAtNode(
      setter.notify,
      arguments: [setter.fieldSource, setter.parameterName],
    );
  }
}
