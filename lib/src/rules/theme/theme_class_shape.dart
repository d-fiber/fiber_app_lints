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
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';

/// An error on a class of the theme that is not a plain holder of values:
/// a `final class` with one `const` constructor without parameters, and
/// getters only.
///
/// A class of the theme only gives values. Nothing extends it, it holds
/// no state, and `Theme` keeps it as a `static const`, which needs a
/// `const` constructor:
///
/// ```dart
/// final class Radii extends FiberRadii {
///   const Radii();
///
///   double get small => 4;
/// }
/// ```
///
/// A class that is not `final`, a missing, second, named, `factory` or
/// non-`const` constructor, a constructor with parameters, a setter, a
/// method, an operator, a static member, a mixin (`with`) and an interface
/// (`implements`) are reported: a mixin would bring methods and state the
/// rules of the theme never read. Only `Theme` holds `static const`
/// members, its parts, each named after its part, and nothing else: no
/// getter, since every value belongs to a part, the change of mode to
/// `Transitions`. The only other static members are the private builders
/// of `Transitions`, the functions a `ThemeChangeAnimation.custom` draws
/// its change with, which a constant animation needs:
///
/// ```dart
/// final class Transitions extends FiberTransitions {
///   const Transitions();
///
///   @override
///   ThemeChangeAnimation get themeChange =>
///       const ThemeChangeAnimation.custom(builder: _wipe, duration: Duration(milliseconds: 300));
///
///   static Widget _wipe(ThemeChangeFrame frame) => Opacity(opacity: 1 - frame.progress, child: frame.previousScreen);
/// }
/// ```
///
/// An instance field is reported by
/// `theme_value_getter`. The quick fix adds the missing `final`, or the
/// `const` of a constructor that can take it: no body, no field in the
/// class, and constant arguments to `super(...)`.
final class ThemeClassShape extends AnalysisRule {
  /// The diagnostic: `{0}` is the class, `{1}` what is wrong with it.
  static const LintCode code = LintCode(
    'theme_class_shape',
    "The class '{0}' of the theme {1}.",
    correctionMessage:
        'Write a final class with one const constructor without parameters, and getters only; only Theme '
        'holds static const members, its parts.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The rule, as the plugin registers it.
  ThemeClassShape()
    : super(
        name: 'theme_class_shape',
        description: 'A class of the theme is final, with one const constructor without parameters, and getters only.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(this, ThemeUnitVisitor(context: context, visitorFor: (part) => _Visitor(this)));
  }
}

/// Reports the classes that break [ThemeClassShape].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeClassShape rule;

  _Visitor(this.rule);

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final name = node.namePart.typeName;
    final extended = ThemePart.extendedBy(node);
    final isTheme = extended == ThemePart.theme;
    void report({required int offset, required int length, required String issue}) =>
        rule.reportAtOffset(offset, length, arguments: <Object>[name.lexeme, issue]);
    if (node.finalKeyword == null || node.abstractKeyword != null || node.sealedKeyword != null) {
      report(offset: name.offset, length: name.length, issue: 'is not a final class');
    }
    final mixins = node.withClause;
    if (mixins != null) report(offset: mixins.offset, length: mixins.length, issue: 'has a mixin');
    final interfaces = node.implementsClause;
    if (interfaces != null) report(offset: interfaces.offset, length: interfaces.length, issue: 'has an interface');
    _checkConstructors(node: node, report: report);
    for (final member in node.body.members) {
      switch (member) {
        case MethodDeclaration(:final name):
          final issue = _issueOf(method: member, isTheme: isTheme, isTransitions: extended == ThemePart.transitions);
          if (issue != null) report(offset: name.offset, length: name.length, issue: issue);
        case FieldDeclaration(:final isStatic, :final fields) when isStatic:
          for (final variable in fields.variables) {
            final isPart =
                isTheme &&
                fields.isConst &&
                <ThemePart>[...ThemePart.held, ...ThemePart.optional].any((part) => part.name == variable.name.lexeme);
            if (isPart) continue;
            report(
              offset: variable.name.offset,
              length: variable.name.length,
              issue: isTheme ? 'has a static member that is not one of its parts' : 'has a static member',
            );
          }
        default:
      }
    }
  }

  /// Reports the constructors of [node] that break [ThemeClassShape], or
  /// its name when it has none.
  static void _checkConstructors({
    required ClassDeclaration node,
    required void Function({required int offset, required int length, required String issue}) report,
  }) {
    final constructors = node.body.members.whereType<ConstructorDeclaration>().toList();
    final primary = node.namePart;
    if (primary is PrimaryConstructorDeclaration) {
      if (constructors.isNotEmpty ||
          primary.constructorName != null ||
          primary.formalParameters.parameters.isNotEmpty) {
        report(
          offset: primary.offset,
          length: primary.length,
          issue: 'has a constructor other than const ${primary.typeName.lexeme}()',
        );
      } else if (primary.constKeyword == null) {
        report(offset: primary.offset, length: primary.length, issue: 'has a constructor that is not const');
      }
      return;
    }
    if (constructors.isEmpty) {
      final name = node.namePart.typeName;
      report(offset: name.offset, length: name.length, issue: 'has no const constructor');
      return;
    }
    for (final constructor in constructors) {
      final range = constructor.errorRange;
      final issue = constructor == constructors.first
          ? _issueOfConstructor(constructor)
          : 'has more than one constructor';
      if (issue != null) report(offset: range.offset, length: range.length, issue: issue);
    }
  }

  /// What is wrong with [method], or `null` for a getter of a part, or
  /// for a builder of a custom change of mode in `Transitions` when
  /// [isTransitions]. `Theme`, [isTheme], has no getter.
  static String? _issueOf({required MethodDeclaration method, required bool isTheme, required bool isTransitions}) {
    if (isTransitions && _isBuilder(method)) return null;
    if (method.isStatic) return 'has a static member';
    if (method.isSetter) return 'has a setter';
    if (method.isOperator) return 'has an operator';
    if (!method.isGetter) return 'has a method';
    if (isTheme) return 'has a value, which belongs to a part';
    return null;
  }

  /// Whether [method] is a private static function, such as the builder
  /// a `ThemeChangeAnimation.custom` draws its change with.
  static bool _isBuilder(MethodDeclaration method) =>
      method.isStatic &&
      !method.isGetter &&
      !method.isSetter &&
      !method.isOperator &&
      method.name.lexeme.startsWith('_');

  /// What is wrong with [constructor], or `null` when it is `const` and
  /// unnamed, without parameters.
  static String? _issueOfConstructor(ConstructorDeclaration constructor) {
    if (constructor.name != null) return 'has a named constructor';
    if (constructor.factoryKeyword != null) return 'has a factory constructor';
    if (constructor.parameters.parameters.isNotEmpty) return 'has a constructor with parameters';
    if (constructor.constKeyword == null) return 'has a constructor that is not const';
    return null;
  }
}
