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
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';

/// An error on a declaration of a file of the theme that is not the class
/// of the file, and on a file of `lib/src/common/theme/` that is not one of
/// the fourteen files of the theme, or `springs.dart`, `surfaces.dart`,
/// `buttons.dart` and the files of the controls when the app has them.
///
/// Each file of `lib/src/common/theme/` holds the class of its part, and
/// nothing else, so a value is always found where its name says:
///
/// ```text
/// borders.dart       Borders extends BaseBorders
/// buttons.dart       Buttons extends BaseButtons, when the app has it
/// checkboxes.dart    Checkboxes extends BaseCheckboxes, when the app has it
/// colors.dart        Colors extends BaseColors, and its groups of colors
/// durations.dart     Durations extends BaseDurations
/// easings.dart       Easings extends BaseEasings
/// fonts.dart         Fonts extends BaseFonts
/// interaction.dart   Interaction extends BaseInteraction
/// layout.dart        Layout extends BaseLayout
/// opacities.dart     Opacities extends BaseOpacities
/// radii.dart         Radii extends BaseRadii
/// radios.dart        Radios extends BaseRadios, when the app has it
/// segmented_controls.dart  SegmentedControls extends BaseSegmentedControls,
///                    when the app has it
/// shadows.dart       Shadows extends BaseShadows
/// sizes.dart         Sizes extends BaseSizes, and its groups of sizes
/// spacing.dart       Spacing extends BaseSpacing
/// springs.dart       Springs extends BaseSprings, when the app has it
/// surfaces.dart      Surfaces extends BaseSurfaces, when the app has it
/// switches.dart      Switches extends BaseSwitches, when the app has it
/// theme.dart         Theme extends BaseTheme
/// transitions.dart   Transitions extends BaseTransitions
/// ```
///
/// An enum, a mixin, an extension, a function or a variable outside the
/// class is reported, and so is a second class, or a class that extends
/// the base of another part, such as `BaseRadii` in `spacing.dart`. A
/// `part` or an `export` directive is reported too: what it brings would
/// escape the rules of the file. A file without the class of its part is
/// reported on its first line. Any other Dart file of the folder or of a
/// folder inside it, such as `brand.dart`, is reported whole: the theme
/// has no other file. The names of the classes are checked by
/// `theme_class_naming`.
final class ThemeFileClasses extends AnalysisRule {
  /// The diagnostic: `{0}` is the file, `{1}` what is wrong with it.
  static const LintCode code = LintCode(
    'theme_file_classes',
    'The file {0} of the theme {1}.',
    correctionMessage:
        'Keep one class for each file of lib/src/common/theme/, as fiber create writes it, and move anything '
        'else out of the theme.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The rule, as the plugin registers it.
  ThemeFileClasses()
    : super(
        name: 'theme_file_classes',
        description: 'Each file of the theme holds the class of its part, and nothing else.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry
      ..addCompilationUnit(
        this,
        ThemeUnitVisitor(
          context: context,
          visitorFor: (part) => _Visitor(rule: this, part: part),
        ),
      )
      ..addCompilationUnit(this, _OtherFileVisitor(rule: this, context: context));
  }

  /// What the file of [part] holds, as the message says it.
  static String expectedIn(ThemePart part) => part.isGrouped
      ? 'final class ${part.className} extends ${part.base}, and the classes of its groups of ${part.name}'
      : 'final class ${part.className} extends ${part.base}';

  /// The first token of [unit] to highlight: its first directive or
  /// declaration, or its first comment, or `null` when it is empty.
  static Token? firstTokenOf(CompilationUnit unit) {
    final first = unit.beginToken;
    final comment = first.precedingComments;
    if (comment != null) return comment;
    return first.isEof ? null : first;
  }
}

/// Reports the declarations that break [ThemeFileClasses].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeFileClasses rule;
  final ThemePart part;

  _Visitor({required this.rule, required this.part});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    var isClassFound = false;
    var isReported = false;
    for (final directive in node.directives) {
      final issue = switch (directive) {
        PartDirective() => 'has a part directive, which brings code the rules of the theme do not read',
        ExportDirective() => 'exports another file, though it holds only ${ThemeFileClasses.expectedIn(part)}',
        _ => null,
      };
      if (issue == null) continue;
      isReported = true;
      rule.reportAtNode(directive, arguments: <Object>[part.file, issue]);
    }
    for (final declaration in node.declarations) {
      if (declaration is ClassDeclaration) {
        final extended = ThemePart.extendedBy(declaration);
        final isGroup = extended == null && part.isGrouped;
        if (isGroup || (extended == part && !isClassFound)) {
          isClassFound = isClassFound || extended == part;
          continue;
        }
      }
      isReported = true;
      final name = _nameOf(declaration);
      final shown = name == null ? 'a declaration' : "'${name.lexeme}'";
      final arguments = <Object>[part.file, 'holds $shown, though it holds only ${ThemeFileClasses.expectedIn(part)}'];
      if (name == null) {
        rule.reportAtNode(declaration, arguments: arguments);
      } else {
        rule.reportAtToken(name, arguments: arguments);
      }
    }
    if (isClassFound || isReported) return;
    final arguments = <Object>[part.file, 'misses its class: ${ThemeFileClasses.expectedIn(part)}'];
    final first = node.directives.firstOrNull;
    if (first != null) {
      rule.reportAtNode(first, arguments: arguments);
      return;
    }
    final token = ThemeFileClasses.firstTokenOf(node);
    rule.reportAtOffset(token?.offset ?? 0, token?.length ?? 0, arguments: arguments);
  }

  /// The name of [declaration], or `null` when it has none, as an
  /// extension without a name or a list of variables.
  static Token? _nameOf(CompilationUnitMember declaration) => switch (declaration) {
    ClassDeclaration(:final namePart) => namePart.typeName,
    EnumDeclaration(:final namePart) => namePart.typeName,
    ExtensionTypeDeclaration(:final namePart) => namePart.typeName,
    MixinDeclaration(:final name) => name,
    ExtensionDeclaration(:final name) => name,
    FunctionDeclaration(:final name) => name,
    TypeAlias(:final name) => name,
    TopLevelVariableDeclaration(:final variables) => variables.variables.first.name,
    _ => null,
  };
}

/// Reports a Dart file of the folder of the theme that is not one of its
/// fourteen files, `springs.dart`, `surfaces.dart`, `buttons.dart` or a
/// file of the controls.
final class _OtherFileVisitor extends SimpleAstVisitor<void> {
  final ThemeFileClasses rule;
  final RuleContext context;

  _OtherFileVisitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    final file = context.currentUnit?.file;
    final path = file == null ? null : FeatureFolder.pathInPackage(file);
    if (path == null || !path.startsWith('${ThemePart.folder}/') || ThemePart.atPath(path) != null) return;
    final token = ThemeFileClasses.firstTokenOf(node);
    rule.reportAtOffset(
      token?.offset ?? 0,
      token?.length ?? 0,
      arguments: <Object>[
        path.substring(ThemePart.folder.length + 1),
        'is not one of the fourteen files of the theme: borders.dart, colors.dart, durations.dart, '
            'easings.dart, fonts.dart, interaction.dart, layout.dart, opacities.dart, radii.dart, shadows.dart, '
            'sizes.dart, spacing.dart, theme.dart and transitions.dart, with springs.dart, surfaces.dart, '
            'buttons.dart, switches.dart, checkboxes.dart, radios.dart and segmented_controls.dart when the app has '
            'them',
      ],
    );
  }
}
