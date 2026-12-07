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
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';

/// A warning on a load started while a provider is made: a call that gives
/// a `Future`, in its constructor or in the value of one of its fields.
///
/// A provider can be made and thrown away without its screen being shown,
/// for example when a `ProviderScope` builds again. A load started in the
/// constructor then runs for nothing, and writes in a provider nobody
/// reads. `initState(BuildContext context)` runs once, for the provider the
/// screen keeps. A closure written in the constructor, such as a listener,
/// runs later and is left alone, and so is a stream it listens to. A
/// `late` field gets its value when it is first read, not while the
/// provider is made, and is left alone too.
///
/// Bad, then good:
///
/// ```dart
/// TasksProvider() : super(TasksState()) {
///   unawaited(_load());
/// }
///
/// TasksProvider() : super(TasksState());
///
/// @override
/// void initState(BuildContext context) {
///   unawaited(_load());
/// }
/// ```
final class LoadInConstructor extends AnalysisRule {
  /// The diagnostic.
  static const LintCode code = LintCode(
    'load_in_constructor',
    'The constructor starts a load.',
    correctionMessage:
        'Start it in initState(BuildContext context): the constructor may '
        'run for a provider that is thrown away.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  LoadInConstructor()
    : super(
        name: 'load_in_constructor',
        description: 'A provider starts its loads in initState.',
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

/// Reads the constructors and the fields of the providers.
final class _Visitor extends SimpleAstVisitor<void> {
  final LoadInConstructor rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    if ((context.currentUnit?.file.path ?? '').endsWith('.g.dart')) return;
    final element = node.declaredFragment?.element;
    if (element == null || !ProviderFile.isProvider(element)) return;
    final finder = _Finder();
    for (final member in node.body.members) {
      if (member is ConstructorDeclaration) {
        for (final initializer in member.initializers) {
          initializer.accept(finder);
        }
        member.body.accept(finder);
      } else if (member is FieldDeclaration &&
          !member.isStatic &&
          member.fields.lateKeyword == null) {
        for (final variable in member.fields.variables) {
          variable.initializer?.accept(finder);
        }
      }
    }
    finder.found.forEach(rule.reportAtNode);
  }
}

/// The outermost calls of a constructor that give a `Future`, outside its
/// closures. `unawaited(load())` is found as a whole.
final class _Finder extends RecursiveAstVisitor<void> {
  final List<Expression> found = <Expression>[];

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (_isUnawaited(node)) {
      if (!_givesAVariable(node)) {
        found.add(node);
      }
      return;
    }
    if (_isFuture(node.staticType)) {
      found.add(node);
      return;
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitCascadeExpression(CascadeExpression node) {
    if (_isFuture(node.staticType)) {
      found.add(node);
      return;
    }
    super.visitCascadeExpression(node);
  }

  /// Whether [unawaited] only lets go of a future kept in a variable or a
  /// parameter, such as `unawaited(loading)`: the load started where the
  /// variable got its value.
  static bool _givesAVariable(MethodInvocation unawaited) {
    final arguments = unawaited.argumentList.arguments;
    final argument = arguments.isEmpty ? null : arguments.first;
    if (argument is! SimpleIdentifier) return false;
    final element = argument.element;
    return element is LocalVariableElement || element is FormalParameterElement;
  }

  @override
  void visitFunctionExpressionInvocation(FunctionExpressionInvocation node) {
    if (_isFuture(node.staticType)) {
      found.add(node);
      return;
    }
    super.visitFunctionExpressionInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (_isFuture(node.staticType)) {
      found.add(node);
      return;
    }
    super.visitInstanceCreationExpression(node);
  }

  static bool _isUnawaited(MethodInvocation node) {
    final element = node.methodName.element;
    return element is TopLevelFunctionElement &&
        element.name == 'unawaited' &&
        element.library.uri.toString() == 'dart:async';
  }

  static bool _isFuture(DartType? type) =>
      type != null && (type.isDartAsyncFuture || type.isDartAsyncFutureOr);
}
