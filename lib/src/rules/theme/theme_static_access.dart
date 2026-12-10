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
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';

/// An error on a class of the theme created outside the place that holds
/// it: `const Colors().action.primary` instead of
/// `Theme.colors.action.primary`.
///
/// `Theme` holds each part once, as a `static const`, and `Colors` holds
/// each group of colors. A screen reads them there, the same way in every
/// file, and a search for `Theme.colors.action` finds every screen that
/// uses the color:
///
/// ```dart
/// const Colors().action.primary   // Theme.colors.action.primary
/// Spacing().large                 // Theme.spacing.large
/// const FeedbackColors().error    // Theme.colors.feedback.error
/// ```
///
/// A part is created in `theme.dart` only, a group of colors in
/// `colors.dart` only, and `Theme` itself anywhere, such as in
/// `lib/main.dart`, which gives it to `FiberApp`. The tests and the
/// generated files are not read. The quick fix reads the value through
/// `Theme`, and imports `theme.dart` when the file does not.
final class ThemeStaticAccess extends AnalysisRule {
  /// The diagnostic: `{0}` is the class, `{1}` how to read it.
  static const LintCode code = LintCode(
    'theme_static_access',
    "The class '{0}' of the theme is created instead of read through Theme.",
    correctionMessage: 'Read it as {1}.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The rule, as the plugin registers it.
  ThemeStaticAccess()
    : super(name: 'theme_static_access', description: 'The app reads the theme through Theme, never creating a part.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addInstanceCreationExpression(this, _Visitor(rule: this, context: context));
  }

  /// The part of the theme that declares [element], or `null` when it is
  /// not a class of the theme.
  static ThemePart? partOf(InterfaceElement element) {
    final segments = element.library.uri.pathSegments;
    if (!element.library.uri.isScheme('package') || segments.length < 2) return null;
    return ThemePart.atPath('lib/${segments.skip(1).join('/')}');
  }

  /// How [element], a class of [part], is read through `Theme`, such as
  /// `Theme.colors` or `Theme.colors.feedback`, or `null` when no getter
  /// of `Colors` gives it.
  static String? readOf({required InterfaceElement element, required ThemePart part}) {
    if (element.supertype?.element.name == part.base) return 'Theme.${part.name}';
    final colors = element.library.classes
        .where((candidate) => candidate.supertype?.element.name == ThemePart.colors.base)
        .firstOrNull;
    final getter = colors?.getters.where((getter) => getter.returnType.element == element).firstOrNull;
    return getter == null ? null : 'Theme.colors.${getter.name}';
  }
}

/// Reports the creations that break [ThemeStaticAccess].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeStaticAccess rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final element = node.constructorName.type.element;
    final file = context.currentUnit?.file;
    final path = file == null ? null : FeatureFolder.pathInPackage(file);
    if (element is! InterfaceElement || path == null || !path.startsWith('lib/') || path.startsWith('lib/gen/')) {
      return;
    }
    final part = ThemePart.atPath(path);
    final declared = ThemeStaticAccess.partOf(element);
    if (declared == null || declared == ThemePart.theme || declared == part) return;
    final isPart = element.supertype?.element.name == declared.base;
    if (isPart && part == ThemePart.theme) return;
    final read = ThemeStaticAccess.readOf(element: element, part: declared);
    rule.reportAtNode(node, arguments: <Object>[element.name ?? '', read ?? 'a value of Theme']);
  }
}
