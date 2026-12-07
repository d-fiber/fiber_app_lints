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
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a controller of Flutter created in a view or one of its
/// widgets: a `TextEditingController`, a `FocusNode`, a `ScrollController`,
/// a `PageController`, a `TabController` or an `AnimationController`.
///
/// A controller holds a state, the text typed or where the list is
/// scrolled, so it lives in the state of the provider, which disposes of
/// it in `dispose`. The view gives it to its widget, and the provider reads
/// and changes it without a widget.
///
/// Bad, then good:
///
/// ```dart
/// // add_task_view.dart
/// TextField(controller: TextEditingController()),
///
/// // add_task_provider.dart
/// final class AddTaskState {
///   TextEditingController title = TextEditingController();
/// }
///
/// @override
/// void dispose() {
///   state.title.dispose();
///   super.dispose();
/// }
///
/// // add_task_view.dart
/// TextField(controller: provider.state.title),
/// ```
///
/// A controller that ticks with the frames, as a `TabController` or an
/// `AnimationController`, takes `this` as its `vsync` in a provider that
/// adds `with ProviderTickerMixin<State>`, created in its constructor or in
/// `initState`:
///
/// ```dart
/// final class SettingsProvider extends ProviderNotifier<SettingsState>
///     with ProviderTickerMixin<SettingsState> {
///   SettingsProvider() : super(SettingsState()) {
///     state.tabs = TabController(length: 2, vsync: this);
///   }
/// }
/// ```
final class ControllerInView extends AnalysisRule {
  /// The diagnostic: `{0}` is the controller with its article, `{1}` how
  /// the provider gives it a `vsync`, when it needs one.
  static const LintCode code = LintCode(
    'controller_in_view',
    'The view creates {0}.',
    correctionMessage:
        'Create it in the state of the provider{1}, dispose of it in the '
        'dispose of the provider, and give provider.state.<name> to the '
        'widget.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ControllerInView()
    : super(
        name: 'controller_in_view',
        description:
            'A controller lives in the state of the provider, not in a view.',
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

/// Reports the controllers that break [ControllerInView].
final class _Visitor extends SimpleAstVisitor<void> {
  final ControllerInView rule;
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
  void visitDotShorthandConstructorInvocation(
    DotShorthandConstructorInvocation node,
  ) => _check(
    constructor: node.constructorName.element,
    offset: node.period.offset,
    end: node.constructorName.end,
  );

  @override
  void visitConstructorReference(ConstructorReference node) => _check(
    constructor: node.constructorName.element,
    offset: node.constructorName.type.offset,
    end: node.constructorName.type.end,
  );

  /// Reports the creation, from [offset] to [end], of the class of
  /// [constructor] when it is a controller: the class, and not the name
  /// written, which may be a typedef or a dot shorthand.
  void _check({
    required Element? constructor,
    required int offset,
    required int end,
  }) {
    if (!ViewFile.isViewOrWidget(context.currentUnit?.file.path ?? '') &&
        !ViewFile.isViewOrWidget(context.definingUnit.file.path)) {
      return;
    }
    final controller = constructor?.enclosingElement;
    if (controller == null || !FlutterElement.isController(controller)) return;
    final name = controller.name ?? '';
    final ticks =
        constructor is ConstructorElement &&
        constructor.formalParameters.any(
          (parameter) => parameter.name == 'vsync',
        );
    rule.reportAtOffset(
      offset,
      end - offset,
      arguments: <Object>[
        '${_article(name)} $name',
        if (ticks)
          ', with vsync: this, in a provider that adds '
              'with ProviderTickerMixin<State>'
        else
          '',
      ],
    );
  }

  /// `an` before a vowel, `a` otherwise: `an AnimationController`.
  static String _article(String name) =>
      RegExp('^[AEIOU]').hasMatch(name) ? 'an' : 'a';
}
