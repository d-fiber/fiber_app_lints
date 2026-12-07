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
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a view that reads `Services`: a widget, or its `State`,
/// goes through its provider, which alone talks to the services.
///
/// The view then only shows a state and forwards the taps, and a test of
/// the provider covers what the screen does, without a widget.
///
/// Bad, then good:
///
/// ```dart
/// onPressed: () => Services.tasks.task.add(title),
///
/// onPressed: () => provider.add(),
/// ```
///
/// The provider reads `Services.tasks.task` itself, and the view creates
/// it without arguments: `create: (_) => TasksProvider()`. A service given
/// to the constructor of a class that is not a view is not reported.
///
/// Code of a view file or of a `widgets/` file that sits outside a widget,
/// such as a top-level function or an extension of `BuildContext`, is
/// part of the screen too, and is reported with the name of its file.
final class NoServiceInView extends AnalysisRule {
  /// The diagnostic: `{0}` is the view.
  static const LintCode code = LintCode(
    'no_service_in_view',
    'The view {0} reads Services itself.',
    correctionMessage:
        'Read the service in a method of the provider, then call that '
        'method from the view, such as provider.add().',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  NoServiceInView()
    : super(
        name: 'no_service_in_view',
        description: 'A view reads the services through its provider.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    registry.addSimpleIdentifier(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the reads that break [NoServiceInView].
final class _Visitor extends SimpleAstVisitor<void> {
  final NoServiceInView rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = switch (node.element) {
      TypeAliasElement(:final aliasedType) => aliasedType.element,
      final other => other,
    };
    if (element == null ||
        !FlutterElement.isGeneratedServices(element) ||
        _isGivenToAProvider(node)) {
      return;
    }
    final view = _viewAround(node)?.name ?? _screenFile();
    if (view == null) return;
    rule.reportAtNode(node, arguments: <Object>[view]);
  }

  /// The view whose code holds `node`: the class, the mixin or the
  /// extension around it, when it is a widget or the `State` of one.
  /// The name of the file visited when it is a view or a widget of
  /// `widgets/`, or a part of one, for the code outside a widget.
  String? _screenFile() {
    final file = context.currentUnit?.file ?? context.definingUnit.file;
    return ViewFile.isViewOrWidget(file.path) ||
            ViewFile.isViewOrWidget(context.definingUnit.file.path)
        ? file.shortName
        : null;
  }

  static InterfaceElement? _viewAround(AstNode node) {
    for (var parent = node.parent; parent != null; parent = parent.parent) {
      final element = switch (parent) {
        ClassDeclaration(:final declaredFragment) => declaredFragment?.element,
        MixinDeclaration(:final declaredFragment) => declaredFragment?.element,
        ExtensionDeclaration(:final declaredFragment) =>
          switch (declaredFragment?.element.extendedType) {
            InterfaceType(:final element) => element,
            _ => null,
          },
        _ => null,
      };
      if (element != null) {
        return FlutterElement.isView(element) ? element : null;
      }
    }
    return null;
  }

  /// Whether the service read from [services] is given to the constructor
  /// of a class that is not a view, such as the provider of the screen.
  static bool _isGivenToAProvider(SimpleIdentifier services) {
    AstNode read = services;
    final parent = services.parent;
    if (parent is PrefixedIdentifier && parent.identifier == services) {
      read = parent;
    }
    while (_isReadOn(read)) {
      read = read.parent!;
    }
    final argument = read.parent is NamedArgument ? read.parent! : read;
    final creation = argument.parent?.parent;
    if (argument.parent is! ArgumentList ||
        creation is! InstanceCreationExpression) {
      return false;
    }
    final created = creation.constructorName.type.element;
    return created is InterfaceElement && !FlutterElement.isView(created);
  }

  /// Whether the parent of [node] reads a member of it.
  static bool _isReadOn(AstNode node) => switch (node.parent) {
    PrefixedIdentifier(:final prefix) => prefix == node,
    PropertyAccess(:final target) => target == node,
    _ => false,
  };
}
