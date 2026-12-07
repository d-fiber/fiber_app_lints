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
import 'package:fiber_app_lints/src/analysis/types/provider_declarations.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a `ProviderBuilder` outside a view, such as in a widget of
/// `widgets/`.
///
/// The view alone reads its provider: it picks what each part of the
/// screen shows with a `ProviderBuilder`, and gives it to the widgets as
/// values and callbacks. A widget then works with any value, is tested
/// without a provider, and the rebuilds of the screen are all in its view.
///
/// Bad, then good:
///
/// ```dart
/// // tasks/widgets/total_tile.dart
/// ProviderBuilder<TasksProvider>(
///   select: (provider) => provider.state.totalText,
///   builder: (provider) {
///     return Text(provider.state.totalText);
///   },
/// ),
///
/// // tasks/tasks_view.dart
/// ProviderBuilder<TasksProvider>(
///   select: (provider) => provider.state.totalText,
///   builder: (provider) {
///     return TotalTile(total: provider.state.totalText);
///   },
/// ),
/// ```
final class ProviderBuilderInView extends AnalysisRule {
  /// The diagnostic.
  static const LintCode code = LintCode(
    'provider_builder_in_view',
    'A ProviderBuilder is used outside a view.',
    correctionMessage:
        'Move the ProviderBuilder to the view, and give the widget the '
        'values it shows as parameters.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ProviderBuilderInView()
    : super(
        name: 'provider_builder_in_view',
        description: 'A ProviderBuilder is used in a view only.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    final visitor = _Visitor(rule: this, context: context);
    registry
      ..addInstanceCreationExpression(this, visitor)
      ..addDotShorthandConstructorInvocation(this, visitor)
      ..addConstructorReference(this, visitor);
  }
}

/// Reports the builders that break [ProviderBuilderInView].
final class _Visitor extends SimpleAstVisitor<void> {
  final ProviderBuilderInView rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) =>
      _check(
        constructor: node.constructorName.element,
        offset: node.constructorName.type.offset,
        end: node.constructorName.type.end,
      );

  @override
  void visitConstructorReference(ConstructorReference node) => _check(
    constructor: node.constructorName.element,
    offset: node.constructorName.type.offset,
    end: node.constructorName.type.end,
  );

  @override
  void visitDotShorthandConstructorInvocation(
    DotShorthandConstructorInvocation node,
  ) => _check(
    constructor: node.constructorName.element,
    offset: node.period.offset,
    end: node.constructorName.end,
  );

  /// Reports the creation, from [offset] to [end], of the class of
  /// [constructor] when it is the `ProviderBuilder` of provider:
  /// the class, and not the name written, which may be a typedef or a dot
  /// shorthand.
  void _check({
    required Element? constructor,
    required int offset,
    required int end,
  }) {
    if (ViewFile.isView(context.currentUnit?.file.path ?? '') ||
        ViewFile.isView(context.definingUnit.file.path)) {
      return;
    }
    final builder = constructor?.enclosingElement;
    if (builder?.name != 'ProviderBuilder' ||
        !(builder?.library?.uri.toString().startsWith(providerLibraryPrefix) ??
            false)) {
      return;
    }
    rule.reportAtOffset(offset, end - offset);
  }
}
