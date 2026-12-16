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
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/project/fiber_app_project.dart';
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
/// `FiberPlatform`, `FiberPlatformFamily` and the `platform` of Fiber or
/// Flutter, such as `Interaction.platform`, are reported; a variable or a
/// parameter of the app named `platform` is not. So is a name of a value,
/// a variable, a function, a parameter or an enum value holding a system,
/// `ios`, `iphone`, `ipad`, `android`, `macos`, `windows`, `linux`, `web`,
/// `fuchsia` or `cupertino`, or a family, `mobile` or `desktop`, as one of
/// its words, such as `androidHeight`. The words are whole: `website`,
/// `cobweb` or `windowsill` hold none. `windows` and `web` are ordinary
/// words too, the windows of a screen and the web of links, so they are
/// reported only in an app whose family runs on that system: `windows` in
/// a desktop app, `web` in a web app, both when the family is unknown. A
/// reference in a doc comment, such as `[Platform]`, is not reported. The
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
  ];

  /// The words of a name that say a system or a family of devices.
  static const List<String> words = <String>[
    ...NameWords.platforms,
    'iphone',
    'ipad',
    'cupertino',
    'mobile',
    'desktop',
  ];

  /// The rule, as the plugin registers it.
  NoPlatformValueInTheme()
    : super(name: 'no_platform_value_in_theme', description: 'No value of the theme depends on the system.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    final family = FiberAppProject.familyOf(context);
    registry.addCompilationUnit(
      this,
      ThemeUnitVisitor(
        context: context,
        visitorFor: (part) => _Visitor(rule: this, words: wordsOf(family)),
      ),
    );
  }

  /// The words a name of the theme of an app of [family] may not hold:
  /// all of [words], but `windows` outside a desktop app and `web` outside
  /// a web app, when the family is known.
  static List<String> wordsOf(String? family) => <String>[
    for (final word in words)
      if (family == null ||
          (word != 'windows' && word != 'web') ||
          (word == 'windows' && family == 'desktop') ||
          (word == 'web' && family == 'web'))
        word,
  ];
}

/// Reports the names that break [NoPlatformValueInTheme].
final class _Visitor extends SimpleAstVisitor<void> {
  final NoPlatformValueInTheme rule;
  final List<String> words;

  _Visitor({required this.rule, required this.words});

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.thisOrAncestorOfType<CommentReference>() != null) return;
    if (!NoPlatformValueInTheme.checks.contains(node.name) && !_isPlatformOfFiber(node)) return;
    rule.reportAtNode(node, arguments: <Object>[node.name]);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) => _checkName(node.name);

  @override
  void visitVariableDeclaration(VariableDeclaration node) => _checkName(node.name);

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) => _checkName(node.name);

  @override
  void visitEnumConstantDeclaration(EnumConstantDeclaration node) => _checkName(node.name);

  @override
  void visitRegularFormalParameter(RegularFormalParameter node) => _checkParameter(node);

  @override
  void visitFieldFormalParameter(FieldFormalParameter node) => _checkParameter(node);

  @override
  void visitSuperFormalParameter(SuperFormalParameter node) => _checkParameter(node);

  void _checkParameter(FormalParameter node) {
    final name = node.name;
    if (name != null) _checkName(name);
  }

  void _checkName(Token name) {
    if (NameWords.find(name: name.lexeme, words: words) == null) return;
    rule.reportAtToken(name, arguments: <Object>[name.lexeme]);
  }

  /// Whether [node] reads the `platform` of a class of Fiber or Flutter,
  /// such as `Interaction.platform` or `ThemeData.platform`.
  static bool _isPlatformOfFiber(SimpleIdentifier node) {
    if (node.name != 'platform') return false;
    final element = node.element;
    final library = element?.library?.uri.toString() ?? '';
    return element is GetterElement &&
        element.enclosingElement is InterfaceElement &&
        (library.startsWith('package:fiber_app/') || FlutterElement.isFlutter(element));
  }
}
