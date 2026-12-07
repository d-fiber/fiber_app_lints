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
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a widget of a `widgets/` folder that opens a screen
/// itself, through `context.navigator`.
///
/// A widget receives everything it needs from its view: the values, and a
/// callback for what a tap does. The view hands the tap to the provider,
/// which navigates, so every route of a screen is in its provider.
///
/// Bad, then good:
///
/// ```dart
/// // widgets/task_tile.dart
/// onTap: () => context.navigator.tasks.task(task.id),
///
/// // widgets/task_tile.dart
/// final void Function() onOpen;
/// onTap: onOpen,
///
/// // tasks_view.dart
/// onOpen: () => provider.openTask(context: context, task: task),
/// ```
final class NavigationInWidget extends AnalysisRule {
  /// The diagnostic.
  static const LintCode code = LintCode(
    'navigation_in_widget',
    'The widget opens a screen itself.',
    correctionMessage:
        'Take a callback from the view, which calls a method of the '
        'provider that navigates.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  NavigationInWidget()
    : super(
        name: 'navigation_in_widget',
        description: 'A widget of widgets/ navigates through a callback.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addSimpleIdentifier(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the reads that break [NavigationInWidget].
final class _Visitor extends SimpleAstVisitor<void> {
  final NavigationInWidget rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  /// Reports each read of the generated `navigator`: `context.navigator`,
  /// or `navigator` alone in an extension of `BuildContext`.
  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name != 'navigator' ||
        !ViewFile.isWidget(context.currentUnit?.file.path ?? '')) {
      return;
    }
    final library = node.element?.library?.uri.path ?? '';
    if (!library.endsWith('/gen/app_routes.g.dart')) return;
    final parent = node.parent;
    if (parent is PrefixedIdentifier && identical(parent.identifier, node)) {
      rule.reportAtNode(parent);
    } else if (parent is PropertyAccess &&
        identical(parent.propertyName, node)) {
      rule.reportAtNode(parent);
    } else {
      rule.reportAtNode(node);
    }
  }
}
