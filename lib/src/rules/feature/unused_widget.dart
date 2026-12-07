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
import 'package:fiber_app_lints/src/analysis/code/lib_uses.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';

/// A warning on a widget of a `widgets/` folder that no other file of
/// `lib/` uses.
///
/// A widget of `widgets/` is a piece of a screen. Once no view and no
/// other widget builds it, it is code that is read, kept up to date and
/// tested for nothing. Only `lib/` counts: a widget that only its tests
/// build is still not on any screen.
///
/// ```dart
/// // lib/src/features/tasks/widgets/task_badge.dart
/// final class TaskBadge extends StatelessWidget { ... } // built nowhere
///
/// // lib/src/features/tasks/tasks/tasks_view.dart
/// TaskBadge(count: provider.state.count), // now it is used
/// ```
///
/// A use is a name in the code of another file: a call, a type, a
/// tear-off. A file that exports the widget's file counts as a use too. A
/// name in a comment or in the text of a string does not.
///
/// The rule reads the files of `lib/` when the widget's file is analyzed.
/// In the editor, a file changed since is seen the next time the widget is
/// opened; `dart analyze` always sees every file.
final class UnusedWidget extends AnalysisRule {
  /// The diagnostic: `{0}` is the widget.
  static const LintCode code = LintCode(
    'unused_widget',
    "'{0}' is not used by any screen.",
    correctionMessage: 'Use it in a view, or remove the file.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UnusedWidget()
    : super(
        name: 'unused_widget',
        description: 'Every widget of a widgets/ folder is used in lib/.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the widgets that break [UnusedWidget].
final class _Visitor extends SimpleAstVisitor<void> {
  final UnusedWidget rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    final path = file == null ? null : FeatureFolder.pathInPackage(file);
    if (file == null ||
        path == null ||
        !path.startsWith('lib/') ||
        path.endsWith('.g.dart') ||
        !path.split('/').contains(FeatureFolder.widgets)) {
      return;
    }
    final widgets = <ClassDeclaration>[
      for (final declaration in node.declarations)
        if (declaration is ClassDeclaration && _isPublicWidget(declaration))
          declaration,
    ];
    if (widgets.isEmpty) return;
    final uses = LibUses.around(file: file, own: <String>{file.path});
    if (uses.isExported) return;
    for (final widget in widgets) {
      final name = widget.namePart.typeName;
      if (uses.names(name.lexeme)) continue;
      rule.reportAtToken(name, arguments: <Object>[name.lexeme]);
    }
  }

  /// Whether [declaration] is a public widget, its `State` left out.
  static bool _isPublicWidget(ClassDeclaration declaration) {
    final element = declaration.declaredFragment?.element;
    return element != null &&
        !element.isPrivate &&
        element.allSupertypes.any(
          (type) => FlutterElement.isFlutterClass(
            element: type.element,
            name: 'Widget',
          ),
        );
  }
}
