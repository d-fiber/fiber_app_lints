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

import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';
import 'package:fiber_app_lints/src/rules/feature/app_layout.dart';

/// The top-level constants of the files of a screen: a view, a widget of
/// `widgets/` or a provider of `lib/`, with their parts.
///
/// Those files read best when their constants come first and each one
/// earns its place: used, and public only when another file needs it.
///
/// ```dart
/// TopConstants.isChecked(context); // settings_view.dart: true
/// TopConstants.publicOf(unit); // `const String title = '...';`
/// TopConstants.readIn(units); // the constants some code reads
/// ```
final class TopConstants {
  const TopConstants._();

  /// Whether the unit [context] analyzes is a view, a widget of `widgets/`
  /// or a provider of `lib/`, or a part of one. A generated `*.g.dart` file
  /// and `lib/gen/` are left out.
  static bool isChecked(RuleContext context) {
    final file = context.currentUnit?.file;
    final path = FeatureFolder.pathInPackage(context.definingUnit.file);
    if (file == null ||
        path == null ||
        file.shortName.endsWith('.g.dart') ||
        !path.startsWith('lib/') ||
        path.startsWith('${AppLayout.generated}/')) {
      return false;
    }
    return ViewFile.isView(path) ||
        ViewFile.isWidget(path) ||
        path.endsWith(ProviderFile.suffix);
  }

  /// Whether the library [context] analyzes is a file of `widgets/`.
  static bool isWidget(RuleContext context) {
    final path = FeatureFolder.pathInPackage(context.definingUnit.file);
    return path != null && ViewFile.isWidget(path);
  }

  /// The public `const` and `final` top-level variables of [unit].
  static List<VariableDeclaration> publicOf(CompilationUnit unit) =>
      <VariableDeclaration>[
        for (final declaration in unit.declarations)
          if (declaration is TopLevelVariableDeclaration &&
              (declaration.variables.isConst || declaration.variables.isFinal))
            for (final variable in declaration.variables.variables)
              if (!variable.name.lexeme.startsWith('_')) variable,
      ];

  /// The top-level variables that the code of [units] reads or writes.
  static Set<Element> readIn(Iterable<CompilationUnit> units) {
    final visitor = _Reads();
    for (final unit in units) {
      unit.accept(visitor);
    }
    return visitor.elements;
  }

  /// The top-level variable [variable] declares, or `null` when the code
  /// is not resolved.
  static Element? elementOf(VariableDeclaration variable) =>
      variable.declaredFragment?.element;
}

/// Collects the top-level variables a piece of code names.
final class _Reads extends RecursiveAstVisitor<void> {
  final Set<Element> elements = <Element>{};

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    if (element is PropertyAccessorElement) {
      elements.add(element.variable);
    } else if (element is TopLevelVariableElement) {
      elements.add(element);
    }
    super.visitSimpleIdentifier(node);
  }
}
