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
import 'package:fiber_app_lints/src/analysis/code/generated_file.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/theme/generated_widgets.dart';

/// A warning on a raw widget of `fiber_app` built in the code of an app
/// that has its own widget for it, generated in `lib/gen/widgets/`.
///
/// `fiber_app` gives raw widgets, such as `RawButton` or `RawText`, which
/// take every look as a parameter. fiber forge builds the widgets of the
/// app on them, one for each raw widget the design of the project uses,
/// with the looks of the project: `Button` is `RawButton` with the styles
/// of the app. A screen that builds `RawButton` by hand gets none of them,
/// and keeps its own look when the design changes:
///
/// ```dart
/// RawButton(style: ..., onPressed: save, child: ...) // reported
///
/// Button.primary(onPressed: save, label: S.tasks.save) // fine
/// ```
///
/// A raw widget the app has no widget for, such as `RawSpinner` when
/// `lib/gen/widgets/` declares no `Spinner`, is not reported. The files of
/// `lib/gen/` and the tests are not read. No quick fix is offered: the
/// generated widget takes the variants of the design, such as `primary`,
/// rather than the styles of the raw one, so the call is written again by
/// hand.
final class RawWidgetInApp extends AnalysisRule {
  /// The diagnostic: `{0}` is the raw widget, `{1}` the generated widget.
  static const LintCode code = LintCode(
    'raw_widget_in_app',
    "'{0}' is built by hand, and the app has its own '{1}' in lib/gen/widgets/.",
    correctionMessage: "Build '{1}', which gives '{0}' the looks of the design of the project.",
    severity: DiagnosticSeverity.WARNING,
  );

  /// The start of the name of every raw widget of `fiber_app`.
  static const String prefix = 'Raw';

  /// The library of `fiber_app` the raw widgets come from.
  static const String _fiberApp = 'package:fiber_app/';

  /// The rule, as the plugin registers it.
  RawWidgetInApp()
    : super(
        name: 'raw_widget_in_app',
        description: 'An app builds its generated widget, such as Button, rather than the raw one, RawButton.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addInstanceCreationExpression(this, _Visitor(rule: this, context: context));
  }

  /// The name of the generated widget that stands for [element], such as
  /// `Button` for `RawButton`, or `null` when [element] is not a raw widget
  /// of `fiber_app`.
  static String? generatedNameOf(InterfaceElement element) {
    final name = element.name;
    final isFromFiber = element.library.uri.toString().startsWith(_fiberApp);
    if (name == null || !isFromFiber || name.length <= prefix.length || !name.startsWith(prefix)) return null;
    return name.substring(prefix.length);
  }
}

/// Reports the raw widgets that break [RawWidgetInApp].
final class _Visitor extends SimpleAstVisitor<void> {
  final RawWidgetInApp rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final element = node.constructorName.element?.enclosingElement;
    if (element == null) return;
    final generated = RawWidgetInApp.generatedNameOf(element);
    final file = context.currentUnit?.file;
    final path = file == null ? null : FeatureFolder.pathInPackage(file);
    final package = file == null ? null : FeatureFolder.packageOf(file);
    if (generated == null || path == null || package == null || isGeneratedPath(path)) return;
    if (!GeneratedWidgets.of(package).declares(generated)) return;
    rule.reportAtNode(node.constructorName, arguments: <Object>[element.name ?? '', generated]);
  }
}
