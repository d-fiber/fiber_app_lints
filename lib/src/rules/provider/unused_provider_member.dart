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
import 'package:fiber_app_lints/src/analysis/provider/declared_member.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';

/// A warning on a private member of a provider, of its state or of their
/// extensions, or on a member of their extension without a name, that the
/// file of the provider never reads.
///
/// Such a member can only be read in its own library, the file of the
/// provider and its parts: once that code stops reading it, it is left
/// behind, and the screen no longer needs it.
///
/// Bad, then good:
///
/// ```dart
/// // add_task_provider.dart
/// final class AddTaskState {
///   AddTaskError? _error;
///   String _draft = ''; // read nowhere
/// }
///
/// final class AddTaskState {
///   AddTaskError? _error;
/// }
/// ```
///
/// What a member overrides, such as `dispose`, and the constructors are
/// left alone. A public member is what the view reads: one no view reads
/// is listed by `fiber code unused`, which reads the whole app at once.
final class UnusedProviderMember extends AnalysisRule {
  /// The diagnostic: `{0}` is the member.
  static const LintCode code = LintCode(
    'unused_provider_member',
    "'{0}' is never read in this file.",
    correctionMessage: "Remove '{0}'.",
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UnusedProviderMember()
    : super(
        name: 'unused_provider_member',
        description:
            'A private member of a provider or its state, or one of their '
            'extension without a name, is read by the file of the provider.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the members that break [UnusedProviderMember].
final class _Visitor extends SimpleAstVisitor<void> {
  final UnusedProviderMember rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final providers = ProviderFile.providersOf(node);
    if (providers.isEmpty) return;
    final references = _References();
    for (final unit in context.allUnits) {
      unit.unit.accept(references);
    }
    for (final provider in providers) {
      final state = provider.stateIn(node);
      final members = <ClassMember>[...provider.declaration.body.members, ...?state?.body.members];
      for (final member in members) {
        for (final declared in DeclaredMember.of(member)) {
          _check(member: declared, references: references.found, isScoped: false);
        }
      }
      for (final declaration in node.declarations) {
        final extended = declaration is ExtensionDeclaration
            ? declaration.declaredFragment?.element.extendedType.element
            : null;
        if (declaration is! ExtensionDeclaration ||
            extended == null ||
            (extended != provider.state.element && extended != provider.declaration.declaredFragment?.element)) {
          continue;
        }
        final isScoped = declaration.name == null;
        for (final member in declaration.body.members) {
          for (final declared in DeclaredMember.of(member)) {
            _check(member: declared, references: references.found, isScoped: isScoped);
          }
        }
      }
    }
  }

  void _check({required DeclaredMember member, required Set<Element> references, required bool isScoped}) {
    final text = member.name.lexeme;
    if (!text.startsWith('_') && !isScoped) return;
    final element = member.element;
    if (element != null && !references.contains(_normalized(element))) {
      rule.reportAtToken(member.name, arguments: <Object>[text]);
    }
  }
}

/// The element a reference to [element] is counted on: the variable of a
/// getter or a setter, the declaration of a member of a generic class.
Element _normalized(Element element) {
  final base = element.baseElement;
  return base is PropertyAccessorElement ? base.variable.baseElement : base;
}

/// The elements a library names, its declarations and its comments left
/// out.
final class _References extends RecursiveAstVisitor<void> {
  final Set<Element> found = <Element>{};

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    _add(node.readElement);
    _add(node.writeElement);
    super.visitAssignmentExpression(node);
  }

  @override
  void visitComment(Comment node) {}

  @override
  void visitFieldFormalParameter(FieldFormalParameter node) {
    final element = node.declaredFragment?.element;
    if (element is FieldFormalParameterElement) {
      _add(element.field);
    }
    super.visitFieldFormalParameter(node);
  }

  @override
  void visitPatternField(PatternField node) {
    _add(node.element);
    super.visitPatternField(node);
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    _add(node.readElement);
    _add(node.writeElement);
    super.visitPostfixExpression(node);
  }

  @override
  void visitPrefixExpression(PrefixExpression node) {
    _add(node.readElement);
    _add(node.writeElement);
    super.visitPrefixExpression(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!node.inDeclarationContext()) {
      _add(node.element);
    }
  }

  void _add(Element? element) {
    if (element != null) {
      found.add(_normalized(element));
    }
  }
}
