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
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a view without `@NavigatorView`: every view is a screen of
/// the generated navigation.
///
/// The annotation gives the view its route, so it can be opened with
/// `context.navigator`, by a deep link and after a reload of the web app.
///
/// Bad, then good:
///
/// ```dart
/// final class SettingsView extends StatelessWidget { ... }
///
/// @NavigatorView(name: 'settings')
/// final class SettingsView extends StatelessWidget { ... }
/// ```
final class NavigatorViewAnnotation extends AnalysisRule {
  /// The diagnostic: `{0}` is the view, `{1}` the route name to suggest.
  static const LintCode code = LintCode(
    'navigator_view_annotation',
    "The view '{0}' has no @NavigatorView.",
    correctionMessage: "Annotate it, such as @NavigatorView(name: '{1}').",
    severity: DiagnosticSeverity.WARNING,
  );

  /// The name of the annotation of the navigator package.
  static const String annotation = 'NavigatorView';

  /// The rule, as the plugin registers it.
  NavigatorViewAnnotation()
    : super(
        name: 'navigator_view_annotation',
        description: 'Every view is annotated with @NavigatorView.',
      );

  @override
  LintCode get diagnosticCode => code;

  /// Whether [meta] is `@NavigatorView`, also when written through an
  /// import prefix or a `typedef`.
  static bool isNavigatorView(Annotation meta) {
    final element = meta.element;
    final type = switch (element) {
      ConstructorElement(:final enclosingElement) => enclosingElement.name,
      PropertyAccessorElement(:final returnType) => returnType.element?.name,
      _ => null,
    };
    final written = switch (meta.name) {
      PrefixedIdentifier(:final identifier) => identifier.name,
      final Identifier identifier => identifier.name,
    };
    return (type ?? written) == annotation;
  }

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    registry.addClassDeclaration(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the views that break [NavigatorViewAnnotation].
final class _Visitor extends SimpleAstVisitor<void> {
  final NavigatorViewAnnotation rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final file = context.currentUnit?.file;
    final name = node.namePart.typeName;
    if (file == null ||
        name.lexeme != ViewFile.viewNameOf(file.path) ||
        node.metadata.any(NavigatorViewAnnotation.isNavigatorView)) {
      return;
    }
    rule.reportAtToken(
      name,
      arguments: <Object>[name.lexeme, _routeOf(name.lexeme)],
    );
  }

  /// The route a view suggests: `addTask` for `AddTaskView`.
  static String _routeOf(String view) {
    final base = view.replaceFirst(RegExp(r'View$'), '');
    return base.isEmpty ? base : '${base[0].toLowerCase()}${base.substring(1)}';
  }
}
