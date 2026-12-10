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
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';

/// An error on `lib/main.dart` of an app whose theme misses a file of
/// `lib/src/common/theme/`.
///
/// Every app keeps its theme in the same folder, one file for each part,
/// as `fiber create` writes it:
///
/// ```text
/// lib/src/common/theme/
///   borders.dart       the widths of the borders
///   colors.dart        the colors, those the app adds included
///   durations.dart     the durations of the animations
///   easings.dart       the curves of the animations
///   fonts.dart         the styles of text of the family
///   interaction.dart   the targets, and the colors of a press, a hover, a focus
///   layout.dart        the paddings of a page and of its content
///   opacities.dart     the opacities, such as that of a disabled control
///   radii.dart         the radii of the corners
///   shadows.dart       the shadows of the cards, the raised controls, the overlays
///   sizes.dart         the sizes of the icons, the controls, the avatars
///   spacing.dart       the spaces
///   theme.dart         the Theme that holds every part
///   transitions.dart   the change of mode, and the other transitions
/// ```
///
/// Every app is then read the same way: a screen finds the color it needs
/// in `colors.dart`, whichever app it belongs to, and no part of the theme
/// ends up inside another one. A missing folder reports every file. The
/// error shows on `lib/main.dart`, which gives the theme to `FiberApp`,
/// since a file that does not exist cannot be highlighted. A package
/// without `lib/main.dart` is not an app, and is not read. A file whose
/// name differs only by its case, such as `Radii.dart`, is missing.
///
/// In the editor, the error is computed when `lib/main.dart` is analyzed:
/// a file added to the folder that nothing imports yet clears it once
/// `lib/main.dart` is analyzed again, at its next edit or at the next
/// `dart analyze`.
final class ThemeFilesInCommonTheme extends AnalysisRule {
  /// The folder of the theme, from the package.
  static const String folder = ThemePart.folder;

  /// The diagnostic: `{0}` is the list of the missing files.
  static const LintCode code = LintCode(
    'theme_files_in_common_theme',
    'The theme of the app has no {0} in $folder/.',
    correctionMessage:
        'Write the theme in $folder/ as fiber create does, one file for each '
        'part: borders.dart, colors.dart, durations.dart, easings.dart, '
        'fonts.dart, interaction.dart, layout.dart, opacities.dart, radii.dart, '
        'shadows.dart, sizes.dart, spacing.dart, theme.dart and transitions.dart.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The files of [folder], one for each part of the theme and
  /// `theme.dart`, which holds them all.
  static const List<String> files = <String>[
    'borders.dart',
    'colors.dart',
    'durations.dart',
    'easings.dart',
    'fonts.dart',
    'interaction.dart',
    'layout.dart',
    'opacities.dart',
    'radii.dart',
    'shadows.dart',
    'sizes.dart',
    'spacing.dart',
    'theme.dart',
    'transitions.dart',
  ];

  /// The start of the app, from the package.
  static const String main = 'lib/main.dart';

  /// The rule, as the plugin registers it.
  ThemeFilesInCommonTheme()
    : super(
        name: 'theme_files_in_common_theme',
        description:
            'An app keeps its theme in lib/src/common/theme/: borders.dart, '
            'colors.dart, durations.dart, easings.dart, fonts.dart, '
            'interaction.dart, layout.dart, opacities.dart, radii.dart, '
            'shadows.dart, sizes.dart, spacing.dart, theme.dart and '
            'transitions.dart.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }

  /// The files of [files] that [package] misses in [folder]. The names
  /// are compared with their case, so a `Radii.dart` does not stand for
  /// `radii.dart`, even on a file system that ignores the case.
  static List<String> missingIn(Folder package) {
    final context = package.provider.pathContext;
    final theme = package.provider.getFolder(context.joinAll(<String>[package.path, ...folder.split('/')]));
    final present = theme.exists
        ? <String>[for (final child in theme.getChildren()) child.shortName]
        : const <String>[];
    return <String>[
      for (final name in files)
        if (!present.contains(name)) name,
    ];
  }

  /// [names] in one phrase, such as `colors.dart and fonts.dart`.
  static String listOf(List<String> names) =>
      names.length == 1 ? names.single : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
}

/// Reports the `lib/main.dart` of an app that breaks
/// [ThemeFilesInCommonTheme].
final class _Visitor extends SimpleAstVisitor<void> {
  final ThemeFilesInCommonTheme rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    final package = file == null ? null : FeatureFolder.packageOf(file);
    final relative = file == null ? null : FeatureFolder.pathInPackage(file);
    if (package == null || relative != ThemeFilesInCommonTheme.main) return;
    final missing = ThemeFilesInCommonTheme.missingIn(package);
    if (missing.isEmpty) return;
    final first = node.beginToken;
    final isEmpty = first.isEof;
    rule.reportAtOffset(
      isEmpty ? 0 : first.offset,
      isEmpty ? 0 : first.length,
      arguments: <Object>[ThemeFilesInCommonTheme.listOf(missing)],
    );
  }
}
