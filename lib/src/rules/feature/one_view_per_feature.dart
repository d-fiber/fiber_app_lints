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
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a view that shares its folder with another view: a
/// feature is one folder with one view, its provider and its `widgets/`.
///
/// Two screens of one domain each get a folder of their own, side by side
/// or inside the folder of the domain, so a folder always says which
/// screen its files belong to.
///
/// Bad, then good:
///
/// ```text
/// lib/src/features/tasks/tasks_view.dart
/// lib/src/features/tasks/add_task_view.dart
///
/// lib/src/features/tasks/tasks/tasks_view.dart
/// lib/src/features/tasks/tasks/tasks_provider.dart
/// lib/src/features/tasks/add_task/add_task_view.dart
/// lib/src/features/tasks/add_task/add_task_provider.dart
/// lib/src/features/tasks/add_task/widgets/title_field.dart
/// ```
final class OneViewPerFeature extends AnalysisRule {
  /// The diagnostic: `{0}` is the view, `{1}` the other views of its
  /// folder, `{2}` the folder to move it to.
  static const LintCode code = LintCode(
    'one_view_per_feature',
    "'{0}' shares its folder with {1}.",
    correctionMessage:
        'Move it, its provider and its widgets to a folder of their own, '
        'such as {2}/.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  OneViewPerFeature()
    : super(
        name: 'one_view_per_feature',
        description: 'A folder holds one view, its provider and its widgets.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the views that break [OneViewPerFeature].
final class _Visitor extends SimpleAstVisitor<void> {
  final OneViewPerFeature rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    if (file == null || !ViewFile.isView(file.path)) return;
    final others = <String>[
      for (final child in file.parent.getChildren())
        if (child is File &&
            child.path != file.path &&
            ViewFile.isView(child.path))
          child.shortName,
    ]..sort();
    final view = FeatureFolder.declarationOf(unit: node, name: file.shortName);
    if (others.isEmpty || view == null) return;
    final base = file.shortName.substring(
      0,
      file.shortName.length - ViewFile.suffix.length,
    );
    rule.reportAtToken(
      view.namePart.typeName,
      arguments: <Object>[
        view.namePart.typeName.lexeme,
        others.join(', '),
        '${file.parent.shortName}/$base',
      ],
    );
  }
}
