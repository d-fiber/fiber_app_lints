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
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a `StatefulWidget` in the file of a view: a view only
/// shows what its provider gives, so its widgets are stateless.
///
/// The provider already has a hook for each moment of the screen:
/// `initState`, `lifeCycle`, `ready`, `visible`, `hidden` and `dispose`. What a `State` would keep goes in the
/// state of the provider.
///
/// A `StatefulBuilder` keeps a state in the view as well, through its
/// `setState`, and is reported the same way.
///
/// Bad, then good:
///
/// ```dart
/// final class CounterView extends StatefulWidget {}
///
/// final class CounterView extends StatelessWidget {}
/// ```
final class StatelessView extends AnalysisRule {
  /// The diagnostic: `{0}` is the widget.
  static const LintCode code = LintCode(
    'stateless_view',
    "'{0}' keeps a state in a view, which only shows what its provider "
        'gives.',
    correctionMessage:
        'Make it a StatelessWidget. Move its state to the state of the '
        'provider, and its code to the hooks of the provider: initState, '
        'lifeCycle, ready, visible, hidden and dispose.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  StatelessView()
    : super(
        name: 'stateless_view',
        description: 'The widgets of a view are StatelessWidget.',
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
      ..addClassDeclaration(this, visitor)
      ..addInstanceCreationExpression(this, visitor);
  }
}

/// Reports the widgets that break [StatelessView].
final class _Visitor extends SimpleAstVisitor<void> {
  final StatelessView rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final element = node.declaredFragment?.element;
    if (element == null ||
        !_isView() ||
        !element.allSupertypes.any(
          (type) => FlutterElement.isFlutterClass(
            element: type.element,
            name: 'StatefulWidget',
          ),
        )) {
      return;
    }
    rule.reportAtToken(
      node.namePart.typeName,
      arguments: <Object>[node.namePart.typeName.lexeme],
    );
  }

  /// Reports a `StatefulBuilder`, whose `setState` keeps a state in the
  /// view without a class.
  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final builder = node.constructorName.element?.enclosingElement;
    if (builder == null ||
        !FlutterElement.isFlutterClass(
          element: builder,
          name: 'StatefulBuilder',
        ) ||
        !_isView()) {
      return;
    }
    rule.reportAtNode(
      node.constructorName.type,
      arguments: <Object>['StatefulBuilder'],
    );
  }

  /// Whether the unit visited is a view, or a part of one.
  bool _isView() =>
      ViewFile.isView(context.currentUnit?.file.path ?? '') ||
      ViewFile.isView(context.definingUnit.file.path);
}
