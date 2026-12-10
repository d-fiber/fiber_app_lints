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

/// An error on logic in a file of the theme: a condition, a loop, an
/// `await`, or a read of the services.
///
/// The theme is a list of values, read the same way on every screen. A
/// value that depends on a condition, on the data or on the services
/// changes the look of the app without a screen asking for it, and cannot
/// be found by reading the theme:
///
/// ```dart
/// Color get banner => Services.user.isPremium ? gold : primary; // in the provider of the screen
/// double get gutter => count > 3 ? 8 : 16;                      // two values: gutter and wideGutter
/// ```
///
/// `if`, `switch`, `? :`, `for`, `while`, `do`, `await` and `Services`
/// are reported. A value derived from another value of the theme, such as
/// `primary.withAlpha(125)` or `48 / 2`, is not logic.
final class NoLogicInTheme extends AnalysisRule {
  /// The diagnostic: `{0}` is what is written.
  static const LintCode code = LintCode(
    'no_logic_in_theme',
    "The theme holds logic: '{0}'.",
    correctionMessage:
        'Give a value, or derive it from another value of the theme; a choice between values belongs to the '
        'provider of the screen.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The rule, as the plugin registers it.
  NoLogicInTheme()
    : super(name: 'no_logic_in_theme', description: 'The theme holds values, and no condition, loop or service.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(this, ThemeUnitVisitor(context: context, visitorFor: (part) => _Visitor(this)));
  }
}

/// Reports the logic that breaks [NoLogicInTheme].
final class _Visitor extends SimpleAstVisitor<void> {
  final NoLogicInTheme rule;

  _Visitor(this.rule);

  @override
  void visitIfStatement(IfStatement node) => _report(node.ifKeyword);

  @override
  void visitIfElement(IfElement node) => _report(node.ifKeyword);

  @override
  void visitSwitchStatement(SwitchStatement node) => _report(node.switchKeyword);

  @override
  void visitSwitchExpression(SwitchExpression node) => _report(node.switchKeyword);

  @override
  void visitConditionalExpression(ConditionalExpression node) =>
      rule.reportAtToken(node.question, arguments: <Object>['? :']);

  @override
  void visitForStatement(ForStatement node) => _report(node.forKeyword);

  @override
  void visitForElement(ForElement node) => _report(node.forKeyword);

  @override
  void visitWhileStatement(WhileStatement node) => _report(node.whileKeyword);

  @override
  void visitDoStatement(DoStatement node) => _report(node.doKeyword);

  @override
  void visitAwaitExpression(AwaitExpression node) => _report(node.awaitKeyword);

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name == 'Services') _report(node.token);
  }

  void _report(Token token) => rule.reportAtToken(token, arguments: <Object>[token.lexeme]);
}
