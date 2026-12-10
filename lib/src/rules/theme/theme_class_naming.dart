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
import 'package:fiber_app_lints/src/analysis/theme/name_words.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';

/// An error on a class of the theme whose name is not the neutral name of
/// what it holds.
///
/// The class of each part is named after the part, `Colors`, `Fonts`,
/// `Spacing`, and so on, and a group of colors after what it colors,
/// ending with `Colors`. A screen then reads `Theme.colors.feedback.error`
/// in every app, and the name says nothing of the app, of a family of
/// devices or of a system, which the theme never depends on:
///
/// ```dart
/// final class AppColors extends FiberColors { ... }  // Colors
/// final class MobileFonts extends FiberFonts { ... } // Fonts
/// final class Feedback { ... }                       // FeedbackColors
/// final class IosActionColors { ... }                // ActionColors
/// ```
///
/// A name starting with `App` (but `AppBar`) and a name holding `Mobile`,
/// `Desktop`, `Web`, `Android`, `Ios`, `MacOS`, `Windows`, `Linux` or
/// `Fuchsia` is reported. The quick fix renames the class in `lib/` and
/// `test/`.
final class ThemeClassNaming extends AnalysisRule {
  /// The diagnostic: `{0}` is the class, `{1}` the name it takes.
  static const LintCode code = LintCode(
    'theme_class_naming',
    "The class '{0}' of the theme is named '{1}'.",
    correctionMessage:
        'Name the class of a part after the part, and a group of colors after what it colors, ending with '
        'Colors, with no app, family or system in the name.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The words a group of colors never holds: the families of devices and
  /// the systems.
  static const List<String> _forbidden = <String>[...NameWords.families, ...NameWords.platforms];

  /// The rule, as the plugin registers it.
  ThemeClassNaming()
    : super(
        name: 'theme_class_naming',
        description: 'The classes of the theme take the neutral name of what they hold.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(
      this,
      ThemeUnitVisitor(
        context: context,
        visitorFor: (part) => _Visitor(rule: this, part: part),
      ),
    );
  }

  /// The name [declaration], a class of the file of [part], takes, or
  /// `null` when its name is right or when it is neither the class of the
  /// part nor a group of colors.
  static String? expectedNameOf({required ClassDeclaration declaration, required ThemePart part}) {
    final name = declaration.namePart.typeName.lexeme;
    final extended = ThemePart.extendedBy(declaration);
    if (extended == part) return name == part.className ? null : part.className;
    if (part != ThemePart.colors || extended != null) return null;
    final words = NameWords.of(name);
    final kept = <String>[];
    for (var index = 0; index < words.length; index++) {
      final word = words[index].toLowerCase();
      final next = index + 1 < words.length ? words[index + 1].toLowerCase() : '';
      if (index == 0 && word == 'app' && next != 'bar') continue;
      if (_forbidden.contains(word)) continue;
      if (_forbidden.contains('$word$next')) {
        index++;
        continue;
      }
      kept.add(words[index]);
    }
    final base = kept.join();
    final expected = base.endsWith('Colors') ? base : '${base}Colors';
    return expected == name || expected == ThemePart.colors.className ? null : expected;
  }
}

/// Reports the classes that break [ThemeClassNaming].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeClassNaming rule;
  final ThemePart part;

  _Visitor({required this.rule, required this.part});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    for (final declaration in node.declarations.whereType<ClassDeclaration>()) {
      final expected = ThemeClassNaming.expectedNameOf(declaration: declaration, part: part);
      if (expected == null) continue;
      final name = declaration.namePart.typeName;
      rule.reportAtToken(name, arguments: <Object>[name.lexeme, expected]);
    }
  }
}
