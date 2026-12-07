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
import 'package:path/path.dart' as p;

/// A warning on a view that does not take the name of its file:
/// `counter_view.dart` holds `CounterView`, and a widget named `...View`
/// lives in a file that ends with `_view.dart`.
///
/// The file, the view and its provider then share one name:
/// `counter_view.dart`, `CounterView`, `counter_provider.dart`. A widget of
/// a `widgets/` folder is a part of a screen and is never read as one, so
/// it may end with `View`, as a `TaskListView` built on Flutter's
/// `ListView`.
final class ViewNaming extends AnalysisRule {
  /// The diagnostic: `{0}` is what is wrong, `{1}` how to fix it.
  static const LintCode code = LintCode(
    'view_naming',
    '{0}',
    correctionMessage: '{1}',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ViewNaming()
    : super(
        name: 'view_naming',
        description:
            'A view takes the name of its file: CounterView in '
            'counter_view.dart.',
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

/// Reports the widgets that break [ViewNaming].
final class _Visitor extends SimpleAstVisitor<void> {
  final ViewNaming rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final element = node.declaredFragment?.element;
    final name = node.namePart.typeName;
    final path = context.currentUnit?.file.path ?? '';
    if (element == null ||
        name.lexeme.startsWith('_') ||
        path.endsWith('.g.dart') ||
        !element.allSupertypes.any(
          (type) => FlutterElement.isFlutterClass(
            element: type.element,
            name: 'Widget',
          ),
        )) {
      return;
    }
    final expected = ViewFile.viewNameOf(path);
    final file = p.basename(path);
    if (expected != null && name.lexeme != expected) {
      rule.reportAtToken(
        name,
        arguments: <Object>[
          "'${name.lexeme}' is in $file, so it is named '$expected'.",
          "Rename it to '$expected', or move it to the widgets/ folder of the feature when it is a part of the view.",
        ],
      );
    } else if (expected == null &&
        name.lexeme.endsWith('View') &&
        !ViewFile.isWidget(path)) {
      rule.reportAtToken(
        name,
        arguments: <Object>[
          "'${name.lexeme}' is a view, so its file ends with _view.dart.",
          _renameTo(name.lexeme),
        ],
      );
    }
  }

  /// How to fix a widget named [name], which ends with `View`, outside the
  /// file of a view: the file of a screen takes its name, and a part of a
  /// screen drops `View`, since a `_view.dart` file is read as a screen.
  static String _renameTo(String name) {
    final file = ViewFile.fileNameOf(name);
    final view = ViewFile.viewNameOf(file);
    final part = name.substring(0, name.length - 'View'.length);
    final screen = view == name
        ? 'Rename the file to $file'
        : "Rename the file to $file and the view to '$view'";
    return part.isEmpty
        ? '$screen.'
        : '$screen when it is a screen; when it is a part of one, rename it '
              "to '$part'.";
  }
}
