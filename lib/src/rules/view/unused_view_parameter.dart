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

/// A warning on a parameter of a view, or of a widget of `widgets/`, that
/// it never reads: it is removed, with its field.
///
/// What a view receives is what the route that opens it carries, and what
/// a widget receives, its view gives. A value nobody reads is still asked
/// of every caller, and of every link to the screen. The `State` of a
/// widget reads it as `widget.<name>`, and any other code of the same file
/// or of its parts, such as an extension of the widget, may read it too. A
/// parameter read in an initializer, as `label = title`, is read.
///
/// Bad, then good:
///
/// ```dart
/// final class SettingsView extends StatelessWidget {
///   final String section;
///
///   const SettingsView({super.key, required this.section});
///
///   @override
///   Widget build(BuildContext context) {
///     return Provider(create: (_) => SettingsProvider(), ...);
///   }
/// }
///
/// final class SettingsView extends StatelessWidget {
///   const SettingsView({super.key});
///   ...
/// }
/// ```
///
/// The `key` given to `super`, a parameter given to `super`, and the
/// parameters of a factory that redirects to another constructor are left
/// alone. The other classes of the file, which are not widgets, are not
/// checked.
final class UnusedViewParameter extends AnalysisRule {
  /// The diagnostic: `{0}` is the parameter.
  static const LintCode code = LintCode(
    'unused_view_parameter',
    "The widget never reads '{0}'.",
    correctionMessage:
        "Remove '{0}' from the constructor, and its field, when the screen "
        'does not need it.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UnusedViewParameter()
    : super(
        name: 'unused_view_parameter',
        description: 'Every parameter of a view or a widget is read by it.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addClassDeclaration(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the parameters that break [UnusedViewParameter].
final class _Visitor extends SimpleAstVisitor<void> {
  final UnusedViewParameter rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final element = node.declaredFragment?.element;
    if (element == null ||
        !_isWidget(element) ||
        !ViewFile.isViewOrWidget(context.currentUnit?.file.path ?? '')) {
      return;
    }
    final read = _ReadElements();
    for (final unit in context.allUnits) {
      for (final other in unit.unit.declarations) {
        if (!identical(other, node)) {
          other.accept(read);
        }
      }
    }
    for (final member in node.body.members) {
      if (member is MethodDeclaration) {
        member.body.accept(read);
      } else if (member is ConstructorDeclaration) {
        for (final initializer in member.initializers) {
          initializer.accept(read);
        }
        member.body.accept(read);
      } else if (member is FieldDeclaration) {
        for (final variable in member.fields.variables) {
          variable.initializer?.accept(read);
        }
      }
    }
    for (final member in node.body.members) {
      if (member is! ConstructorDeclaration ||
          member.redirectedConstructor != null) {
        continue;
      }
      for (final parameter in member.parameters.parameters) {
        final name = parameter.name;
        final element = parameter.declaredFragment?.element;
        if (name == null ||
            element == null ||
            element is SuperFormalParameterElement ||
            _isRead(element: element, read: read.elements)) {
          continue;
        }
        rule.reportAtToken(name, arguments: <Object>[name.lexeme]);
      }
    }
  }

  /// Whether [element] is a widget: its `State`, and the other classes of
  /// the file, read its parameters.
  static bool _isWidget(ClassElement element) => element.allSupertypes.any(
    (type) =>
        FlutterElement.isFlutterClass(element: type.element, name: 'Widget'),
  );

  static bool _isRead({
    required FormalParameterElement element,
    required Set<Element> read,
  }) {
    if (element is FieldFormalParameterElement) {
      final field = element.field;
      return read.contains(element) ||
          (field != null &&
              (read.contains(field) || read.contains(field.getter)));
    }
    return read.contains(element);
  }
}

/// The elements a part of the class reads.
final class _ReadElements extends RecursiveAstVisitor<void> {
  final Set<Element> elements = <Element>{};

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    if (element != null) {
      elements.add(element);
      if (element is GetterElement) {
        final variable = element.variable;
        elements.add(variable);
      }
    }
    super.visitSimpleIdentifier(node);
  }
}
