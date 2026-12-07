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
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';
import 'package:fiber_app_lints/src/rules/feature/app_layout.dart';
import 'package:path/path.dart' as p;

/// A warning on a public declaration, other than its widget, in a file of
/// `widgets/`: `widgets/task_list.dart` shares `TaskList` and nothing else.
///
/// The name of the file is the name of the widget, so a widget is found
/// from its name, and a file never hides a second widget others build.
/// What helps build the widget stays in the file, private: a small widget,
/// an extension, an enum, a function or a constant. The `State` of a
/// `StatefulWidget` stays next to its widget.
///
/// Bad, then good:
///
/// ```dart
/// // tasks/widgets/task_list.dart
/// final class TaskList extends StatelessWidget { ... }
/// final class EmptyTasks extends StatelessWidget { ... }
///
/// // tasks/widgets/task_list.dart
/// final class TaskList extends StatelessWidget { ... }
/// final class _EmptyTasks extends StatelessWidget { ... }
/// ```
///
/// A second widget other files build moves to a file of its own, such as
/// `widgets/empty_tasks.dart`.
final class OneWidgetPerFile extends AnalysisRule {
  /// The diagnostic: `{0}` is what is declared, `{1}` the file, `{2}` the
  /// widget it holds.
  static const LintCode code = LintCode(
    'one_widget_per_file',
    "'{0}' is public in {1}, whose only public declaration is '{2}'.",
    correctionMessage:
        'Make it private, or move it to a file of its own in widgets/. The '
        "widget of the file is named '{2}'.",
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  OneWidgetPerFile()
    : super(
        name: 'one_widget_per_file',
        description:
            'A file of widgets/ declares one public widget, named after the '
            'file.',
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

  /// The widget a file of `widgets/` named [path] holds: `TaskList` for
  /// `task_list.dart`.
  static String widgetNameOf(String path) => p
      .basenameWithoutExtension(path)
      .split('_')
      .where((word) => word.isNotEmpty)
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join();
}

/// Reports the declarations that break [OneWidgetPerFile].
final class _Visitor extends SimpleAstVisitor<void> {
  final OneWidgetPerFile rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    final path = file == null ? null : FeatureFolder.pathInPackage(file);
    if (path == null ||
        path.startsWith('${AppLayout.generated}/') ||
        !ViewFile.isWidget(path) ||
        path.endsWith('.g.dart')) {
      return;
    }
    final expected = OneWidgetPerFile.widgetNameOf(path);
    for (final declaration in node.declarations) {
      if (declaration is ClassDeclaration &&
          (declaration.namePart.typeName.lexeme == expected ||
              _isStateOf(declaration: declaration, widget: expected))) {
        continue;
      }
      for (final name in _namesOf(declaration)) {
        if (name.lexeme.startsWith('_')) continue;
        rule.reportAtToken(
          name,
          arguments: <Object>[name.lexeme, p.basename(path), expected],
        );
      }
    }
  }

  /// Whether [declaration] is the `State` of the widget named [widget],
  /// which a `StatefulWidget` cannot go without.
  static bool _isStateOf({
    required ClassDeclaration declaration,
    required String widget,
  }) =>
      declaration.declaredFragment?.element.allSupertypes.any(
        (type) =>
            FlutterElement.isFlutterClass(
              element: type.element,
              name: 'State',
            ) &&
            type.typeArguments.length == 1 &&
            type.typeArguments.first.element?.name == widget,
      ) ??
      false;

  /// The names [declaration] gives: one, or one per variable of a list
  /// such as `const int a = 1, b = 2;`, or none for an extension without
  /// a name.
  static List<Token> _namesOf(CompilationUnitMember declaration) =>
      switch (declaration) {
        ClassDeclaration(:final namePart) => <Token>[namePart.typeName],
        EnumDeclaration(:final namePart) => <Token>[namePart.typeName],
        ExtensionTypeDeclaration(:final namePart) => <Token>[namePart.typeName],
        MixinDeclaration(:final name) => <Token>[name],
        ExtensionDeclaration(:final name) => <Token>[?name],
        FunctionDeclaration(:final name) => <Token>[name],
        TypeAlias(:final name) => <Token>[name],
        TopLevelVariableDeclaration(:final variables) => <Token>[
          for (final variable in variables.variables) variable.name,
        ],
        _ => <Token>[declaration.firstTokenAfterCommentAndMetadata],
      };
}
