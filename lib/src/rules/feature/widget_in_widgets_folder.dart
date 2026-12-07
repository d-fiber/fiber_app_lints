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
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a widget of a feature that is not in its `widgets/`
/// folder.
///
/// A feature is a folder of `lib/src/features/`, such as
/// `lib/src/features/settings/`: its view, its provider, and the widgets the
/// view is built from in `lib/src/features/settings/widgets/`. Each part of
/// a screen is then where its name says. The widgets outside
/// `lib/src/features/`, like the app of `main.dart` and those
/// `lib/src/common/` shares between the screens, belong to no feature.
///
/// Bad, then good:
///
/// ```dart
/// // lib/src/features/tasks/task_tile.dart
/// final class TaskTile extends StatelessWidget { ... }
///
/// // lib/src/features/tasks/widgets/task_tile.dart
/// final class TaskTile extends StatelessWidget { ... }
/// ```
///
/// The view stays next to its provider, and the other declarations of the
/// file of a view are the concern of `one_class_per_view`.
final class WidgetInWidgetsFolder extends AnalysisRule {
  /// The diagnostic: `{0}` is the widget, `{1}` the folder it belongs to.
  static const LintCode code = LintCode(
    'widget_in_widgets_folder',
    "The widget '{0}' is outside the widgets/ folder of its feature.",
    correctionMessage: 'Move it to {1}.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The name of the folder of the widgets of a feature.
  static const String folder = 'widgets';

  /// The rule, as the plugin registers it.
  WidgetInWidgetsFolder()
    : super(
        name: 'widget_in_widgets_folder',
        description:
            'The widgets of a feature live in its widgets/ folder, its view '
            'aside.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    registry.addClassDeclaration(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the widgets that break [WidgetInWidgetsFolder].
final class _Visitor extends SimpleAstVisitor<void> {
  final WidgetInWidgetsFolder rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final file = context.currentUnit?.file;
    final path = file == null ? null : FeatureFolder.pathInPackage(file);
    final element = node.declaredFragment?.element;
    if (path == null ||
        element == null ||
        !path.startsWith('${FeatureFolder.features}/') ||
        path.endsWith('.g.dart') ||
        ViewFile.isView(path) ||
        !element.allSupertypes.any(
          (type) => FlutterElement.isFlutterClass(
            element: type.element,
            name: 'Widget',
          ),
        )) {
      return;
    }
    final folders = path.substring(FeatureFolder.features.length + 1).split('/')
      ..removeLast();
    if (folders.contains(WidgetInWidgetsFolder.folder)) return;
    final feature = folders.isEmpty ? '<feature>' : folders.join('/');
    rule.reportAtToken(
      node.namePart.typeName,
      arguments: <Object>[
        node.namePart.typeName.lexeme,
        '${FeatureFolder.features}/$feature/${WidgetInWidgetsFolder.folder}/${path.split('/').last}',
      ],
    );
  }
}
