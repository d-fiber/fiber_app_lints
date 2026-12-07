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
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';

/// A warning on a navigation through Flutter's `Navigator`: a Fiber app
/// opens and closes its screens through the generated `context.navigator`.
///
/// A screen opened with `Navigator` has no URL, so a deep link or a reload
/// cannot open it again, and its parameters are not checked by the
/// compiler.
///
/// Bad, then good:
///
/// ```dart
/// Navigator.push(context, MaterialPageRoute(builder: (_) => TaskView()));
/// Navigator.of(context).pop(true);
///
/// context.navigator.tasks.addTask();
/// context.navigator.pop(true);
/// ```
///
/// `Navigator.of` alone, which only finds the navigator, is not reported.
final class UseTypedNavigation extends AnalysisRule {
  /// The diagnostic: `{0}` is the method of `Navigator`.
  static const LintCode code = LintCode(
    'use_typed_navigation',
    'Navigator.{0} opens or closes a screen outside the generated navigation.',
    correctionMessage:
        'Use context.navigator: context.navigator.<screen>() to open a '
        'screen, context.navigator.pop() to close it.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UseTypedNavigation()
    : super(
        name: 'use_typed_navigation',
        description:
            'A screen is opened and closed through the generated '
            'context.navigator.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    final visitor = _Visitor(rule: this, context: context);
    registry
      ..addMethodInvocation(this, visitor)
      ..addPrefixedIdentifier(this, visitor)
      ..addPropertyAccess(this, visitor);
  }
}

/// The methods of `Navigator` that only find it.
const Set<String> _lookups = <String>{'of', 'maybeOf'};

/// Reports the calls that break [UseTypedNavigation].
final class _Visitor extends SimpleAstVisitor<void> {
  final UseTypedNavigation rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitMethodInvocation(MethodInvocation node) =>
      _check(node: node, method: node.methodName);

  /// A tear-off such as `onPressed: Navigator.pop`.
  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) =>
      _check(node: node, method: node.identifier);

  /// A tear-off such as `onPressed: Navigator.of(context).pop`.
  @override
  void visitPropertyAccess(PropertyAccess node) =>
      _check(node: node, method: node.propertyName);

  void _check({required AstNode node, required SimpleIdentifier method}) {
    final element = method.element;
    if ((context.currentUnit?.file.path ?? '').endsWith('.g.dart') ||
        element is! MethodElement ||
        _lookups.contains(element.name)) {
      return;
    }
    final owner = element.enclosingElement;
    if (owner == null ||
        !(FlutterElement.isFlutterClass(element: owner, name: 'Navigator') ||
            FlutterElement.isFlutterClass(
              element: owner,
              name: 'NavigatorState',
            ))) {
      return;
    }
    rule.reportAtNode(node, arguments: <Object>[method.name]);
  }
}
