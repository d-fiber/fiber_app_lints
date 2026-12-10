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
import 'package:fiber_app_lints/src/analysis/theme/fiber_overrides.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';

/// A note on a member of an app that overrides another one without
/// `@override`, but for the values of the theme Fiber gives a default for.
///
/// It takes the place of the `annotate_overrides` of Dart, which the lints
/// of `fiber_app` turn off. The theme of an app writes the values Fiber
/// requires with `@override`, and the values Fiber gives a default for,
/// such as the `pressed` color of the interaction, as plain getters of its
/// own, as it writes the values it adds: the file of a part then reads as
/// the list of its values, and the `@override` marks only what the app
/// cannot leave out. Everywhere else, an override is written with
/// `@override`, so that it breaks the build once the member it overrides
/// is gone. A quick fix adds it.
///
/// ```dart
/// // lib/src/common/theme/interaction.dart
/// Color get pressed => brandAt(0.16); // fine: Fiber gives pressed a default
///
/// // lib/src/features/home/widgets/task_tile.dart
/// Widget build(BuildContext context) => ...; // @override Widget build(...)
/// ```
final class AnnotateOverridesOutsideTheme extends AnalysisRule {
  /// The diagnostic: `{0}` is the member.
  static const LintCode code = LintCode(
    'annotate_overrides_outside_theme',
    "The member '{0}' overrides an inherited member but isn't annotated with '@override'.",
    correctionMessage: "Try adding the '@override' annotation.",
    severity: DiagnosticSeverity.INFO,
  );

  /// The rule, as the plugin registers it.
  AnnotateOverridesOutsideTheme()
    : super(
        name: 'annotate_overrides_outside_theme',
        description: 'An override is annotated, but for the values of the theme Fiber gives a default for.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(rule: this, context: context);
    registry
      ..addMethodDeclaration(this, visitor)
      ..addFieldDeclaration(this, visitor);
  }
}

/// Reports the members that break [AnnotateOverridesOutsideTheme].
final class _Visitor extends SimpleAstVisitor<void> {
  final AnnotateOverridesOutsideTheme rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitMethodDeclaration(MethodDeclaration node) => _check(member: node, name: node.name);

  @override
  void visitFieldDeclaration(FieldDeclaration node) => _check(member: node, name: node.fields.variables.first.name);

  void _check({required ClassMember member, required Token name}) {
    if (member.metadata.any((annotation) => annotation.name.name == 'override')) return;
    final overridden = FiberOverrides.overriddenBy(member);
    if (overridden.isEmpty) return;
    if (overridden.every(FiberOverrides.isOptional) && ThemePart.of(context) != null) return;
    rule.reportAtToken(name, arguments: <Object>[name.lexeme]);
  }
}
