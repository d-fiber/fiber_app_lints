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

/// A note on an abstract class that declares one method and nothing else,
/// where a function would do, but for a group of log messages.
///
/// It takes the place of the `one_member_abstracts` of Dart, which the
/// lints of `fiber_app` turn off. A group of log messages annotated with
/// `@Log` is an abstract class from which the typed messages are
/// generated: it may declare one message only, and grows with the feature.
///
/// ```dart
/// abstract final class Sorter { // a function would do
///   void sort(List<int> values);
/// }
///
/// @Log(tag: 'catalog')
/// abstract final class CatalogLogs { // fine: a group of log messages
///   @InfoLog('Catalog entry opened.')
///   void opened({required CatalogEntry entry});
/// }
/// ```
final class OneMemberAbstractsOutsideLogs extends AnalysisRule {
  /// The diagnostic: `{0}` is the method.
  static const LintCode code = LintCode(
    'one_member_abstracts_outside_logs',
    'Unnecessary use of an abstract class.',
    correctionMessage: "Try making '{0}' a top-level function and removing the class.",
    severity: DiagnosticSeverity.INFO,
  );

  /// The rule, as the plugin registers it.
  OneMemberAbstractsOutsideLogs()
    : super(
        name: 'one_member_abstracts_outside_logs',
        description: 'An abstract class with one method is a function, but for a group of log messages.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addClassDeclaration(this, _Visitor(this));
  }
}

/// Reports the classes that break [OneMemberAbstractsOutsideLogs].
final class _Visitor extends SimpleAstVisitor<void> {
  final OneMemberAbstractsOutsideLogs rule;

  _Visitor(this.rule);

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    if (node.abstractKeyword == null || node.extendsClause != null) return;
    final element = node.declaredFragment?.element;
    if (element == null ||
        element.interfaces.isNotEmpty ||
        element.mixins.isNotEmpty ||
        element.fields.any((field) => field.isOriginDeclaration) ||
        element.getters.any((getter) => !getter.variable.isOriginDeclaration) ||
        element.setters.isNotEmpty ||
        element.metadata.annotations.any(_isLogGroup)) {
      return;
    }
    final methods = element.methods;
    if (methods.length != 1) return;
    final name = methods.single.name;
    if (name == null) return;
    rule.reportAtToken(node.namePart.typeName, arguments: <Object>[name]);
  }

  /// Whether [annotation] is the `@Log` of fiber_log, or its `@LogMessages`
  /// up to fiber_log 1.
  static bool _isLogGroup(ElementAnnotation annotation) {
    final constructor = annotation.element;
    if (constructor is! ConstructorElement) return false;
    final type = constructor.enclosingElement;
    final library = type.library.uri.toString();
    return (type.name == 'Log' || type.name == 'LogMessages') && library.startsWith('package:fiber_log/');
  }
}
