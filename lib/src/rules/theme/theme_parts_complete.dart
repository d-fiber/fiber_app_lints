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
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';

/// An error on a `Theme` that does not hold each part of the theme as a
/// `static const` named after it, given to `FiberTheme` under its own
/// name.
///
/// A screen reads every value through `Theme`, with no `BuildContext`,
/// and `FiberApp` reads the parts Fiber needs through the constructor of
/// `FiberTheme`. Both read the same objects only when each part is held
/// once and given once, to its own parameter:
///
/// ```dart
/// final class Theme extends FiberTheme {
///   static const Colors colors = Colors();
///   static const Fonts fonts = Fonts();
///   static const Interaction interaction = Interaction();
///   static const Spacing spacing = Spacing();
///   static const Radii radii = Radii();
///   static const Durations durations = Durations();
///
///   const Theme()
///     : super(
///         colors: colors,
///         fonts: fonts,
///         interaction: interaction,
///         spacing: spacing,
///         radii: radii,
///         durations: durations,
///       );
/// }
/// ```
///
/// A missing part, a part of another type or not `const`, a `super` call
/// that misses a part, and a part given to the parameter of another one
/// (`spacing: radii`) are reported. The quick fix adds the missing parts
/// and writes the `super` call again.
final class ThemePartsComplete extends AnalysisRule {
  /// The diagnostic: `{0}` is what is missing or wrong.
  static const LintCode code = LintCode(
    'theme_parts_complete',
    'Theme does not hold every part of the theme: {0}.',
    correctionMessage:
        'Hold each part as static const <Part> <part> = <Part>();, and give it to super(<part>: <part>), as '
        'fiber create writes it.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The rule, as the plugin registers it.
  ThemePartsComplete()
    : super(
        name: 'theme_parts_complete',
        description: 'Theme holds each part of the theme as a static const, and gives it to FiberTheme.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(
      this,
      ThemeUnitVisitor(context: context, visitorFor: (part) => part == ThemePart.theme ? _Visitor(this) : null),
    );
  }

  /// The `static const` of [declaration] that holds [part], or `null`.
  static VariableDeclaration? staticOf({required ClassDeclaration declaration, required ThemePart part}) {
    for (final member in declaration.body.members) {
      if (member is! FieldDeclaration || !member.isStatic) continue;
      for (final variable in member.fields.variables) {
        if (variable.name.lexeme == part.name) return variable;
      }
    }
    return null;
  }

  /// The `super(...)` of the constructor of [declaration], or `null`.
  static SuperConstructorInvocation? superOf(ClassDeclaration declaration) {
    for (final constructor in declaration.body.members.whereType<ConstructorDeclaration>()) {
      for (final initializer in constructor.initializers) {
        if (initializer is SuperConstructorInvocation) return initializer;
      }
    }
    return null;
  }

  /// The argument of [invocation] named [name], or `null`.
  static NamedArgument? argumentOf({required SuperConstructorInvocation invocation, required String name}) {
    for (final argument in invocation.argumentList.arguments) {
      if (argument is NamedArgument && argument.name.lexeme == name) return argument;
    }
    return null;
  }

  /// Whether [declaration] holds and gives every part as the rule asks.
  static bool isComplete(ClassDeclaration declaration) {
    final invocation = superOf(declaration);
    return invocation != null &&
        ThemePart.held.every((part) => issuesOf(declaration: declaration, part: part, invocation: invocation).isEmpty);
  }

  /// What is wrong with how [declaration] holds [part], and gives it to
  /// [invocation], each at the token it is reported on.
  static List<PartIssue> issuesOf({
    required ClassDeclaration declaration,
    required ThemePart part,
    required SuperConstructorInvocation? invocation,
  }) {
    final issues = <PartIssue>[];
    final name = declaration.namePart.typeName;
    final variable = staticOf(declaration: declaration, part: part);
    final list = variable?.parent;
    if (variable == null || list is! VariableDeclarationList) {
      issues.add(PartIssue(text: 'no static const ${part.className} ${part.name}', at: name));
    } else if (!list.isConst || _typeNameOf(list) != part.className) {
      issues.add(PartIssue(text: '${part.name} is not a static const ${part.className}', at: variable.name));
    }
    if (invocation == null) return issues;
    final argument = argumentOf(invocation: invocation, name: part.name);
    final value = argument?.argumentExpression;
    if (argument == null) {
      issues.add(PartIssue(text: 'super(...) misses ${part.name}', at: invocation.superKeyword));
    } else if (value is! SimpleIdentifier || value.name != part.name) {
      issues.add(PartIssue(text: '${part.name} is given ${value?.toSource()}', at: argument.name));
    }
    return issues;
  }

  static String? _typeNameOf(VariableDeclarationList list) => switch (list.type) {
    NamedType(:final name) => name.lexeme,
    _ => null,
  };
}

/// What is wrong with how `Theme` holds or gives a part, and the token
/// it is reported on.
final class PartIssue {
  /// What is wrong, as the message says it.
  final String text;

  /// Where it is reported.
  final Token at;

  /// The issue [text], reported on [at].
  const PartIssue({required this.text, required this.at});
}

/// Reports the `Theme` that breaks [ThemePartsComplete].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemePartsComplete rule;

  _Visitor(this.rule);

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final declaration = ThemePart.theme.classIn(node);
    if (declaration == null) return;
    final invocation = ThemePartsComplete.superOf(declaration);
    final constructors = declaration.body.members.whereType<ConstructorDeclaration>();
    if (invocation == null && constructors.isNotEmpty) {
      final range = constructors.first.errorRange;
      rule.reportAtOffset(range.offset, range.length, arguments: <Object>['no super(...) gives the parts']);
    }
    for (final part in ThemePart.held) {
      for (final issue in ThemePartsComplete.issuesOf(declaration: declaration, part: part, invocation: invocation)) {
        rule.reportAtToken(issue.at, arguments: <Object>[issue.text]);
      }
    }
  }
}
