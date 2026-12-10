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
import 'package:fiber_app_lints/src/analysis/theme/name_words.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';

/// An error on a value of the theme that depends on the system the app
/// runs on: a check of the platform, or a name that holds a system.
///
/// The theme library of the family already fits the theme to each system:
/// Fiber works out the smallest size of what the user touches as the app
/// runs, and a style of text that differs from one system to another is a
/// `ThemeFont` with a `Font` for each system of the family, such as
/// `ThemeFont(android: ..., ios: ...)`, which picks the right one. Any
/// other value of the app is the same everywhere, so the theme reads the
/// same on every device and a screen never asks which system it is on:
///
/// ```dart
/// double get target => Platform.isIOS ? 44 : 48; // Theme.interaction.minTarget
/// double get iosPadding => 20;                   // double get padding => 20;
/// TextStyle get iosTitle => ...;                 // TextStyle get title => const ThemeFont(android: ..., ios: ...).style;
/// ```
///
/// The names of the arguments of a `ThemeFont`, `android`, `ios`,
/// `macos`, `windows` and `linux`, are not reported.
///
/// `Platform`, `defaultTargetPlatform`, `TargetPlatform`, `kIsWeb`,
/// `FiberPlatform`, `FiberPlatformFamily` and the `platform` of
/// `Interaction` are reported, and so is a name of a value or a variable
/// holding `ios`, `android`, `macos`, `windows`, `linux`,
/// `web` or `fuchsia` as one of its words, such as `androidHeight`. The
/// names of the classes are checked by `theme_class_naming`.
final class NoPlatformValueInTheme extends AnalysisRule {
  /// The diagnostic: `{0}` is the name.
  static const LintCode code = LintCode(
    'no_platform_value_in_theme',
    "The theme depends on the system with '{0}'.",
    correctionMessage:
        'Give one value for every system: the theme library of the family already fits the theme to each '
        'one, and a style of text takes a Font for each system with ThemeFont(...).',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The names that check the system the app runs on.
  static const List<String> checks = <String>[
    'Platform',
    'defaultTargetPlatform',
    'TargetPlatform',
    'kIsWeb',
    'FiberPlatform',
    'FiberPlatformFamily',
    'platform',
  ];

  /// The rule, as the plugin registers it.
  NoPlatformValueInTheme()
    : super(name: 'no_platform_value_in_theme', description: 'No value of the theme depends on the system.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(this, ThemeUnitVisitor(context: context, visitorFor: (part) => _Visitor(this)));
  }
}

/// Reports the names that break [NoPlatformValueInTheme].
final class _Visitor extends SimpleAstVisitor<void> {
  final NoPlatformValueInTheme rule;

  _Visitor(this.rule);

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!NoPlatformValueInTheme.checks.contains(node.name)) return;
    rule.reportAtNode(node, arguments: <Object>[node.name]);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) => _checkName(node.name);

  @override
  void visitVariableDeclaration(VariableDeclaration node) => _checkName(node.name);

  void _checkName(Token name) {
    if (NameWords.find(name: name.lexeme, words: NameWords.platforms) == null) return;
    rule.reportAtToken(name, arguments: <Object>[name.lexeme]);
  }
}
