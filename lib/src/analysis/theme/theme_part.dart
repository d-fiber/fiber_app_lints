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

import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';

/// A file of the theme of an app and the class it holds, as fiber forge
/// generates them in `lib/gen/theme/`, one file for each part.
///
/// The rules of the theme read a file through its part, so they agree on
/// what each file holds and on how a screen reads it:
///
/// ```dart
/// final part = ThemePart.of(context); // ThemePart.spacing for spacing.g.dart
/// part?.className; // Spacing
/// part?.base; // BaseSpacing
/// ```
enum ThemePart {
  /// `borders.g.dart`: `Borders`, the widths of the borders.
  borders(className: 'Borders', base: 'BaseBorders'),

  /// `colors.g.dart`: `Colors`, and its groups of colors.
  colors(className: 'Colors', base: 'BaseColors'),

  /// `durations.g.dart`: `Durations`, the durations of the animations.
  durations(className: 'Durations', base: 'BaseDurations'),

  /// `easings.g.dart`: `Easings`, the curves of the animations.
  easings(className: 'Easings', base: 'BaseEasings'),

  /// `fonts.g.dart`: `Fonts`, the styles of text.
  fonts(className: 'Fonts', base: 'BaseFonts'),

  /// `interaction.g.dart`: `Interaction`, the colors of a press, a hover, a
  /// focus, and the sizes of what the user touches.
  interaction(className: 'Interaction', base: 'BaseInteraction'),

  /// `layout.g.dart`: `Layout`, the paddings and the other measures that
  /// place the content on a screen.
  layout(className: 'Layout', base: 'BaseLayout'),

  /// `opacities.g.dart`: `Opacities`, the opacities, from 0 to 1.
  opacities(className: 'Opacities', base: 'BaseOpacities'),

  /// `radii.g.dart`: `Radii`, the radii of the corners.
  radii(className: 'Radii', base: 'BaseRadii'),

  /// `shadows.g.dart`: `Shadows`, the shadows, each a list of `BoxShadow`.
  shadows(className: 'Shadows', base: 'BaseShadows'),

  /// `sizes.g.dart`: `Sizes`, and its groups of sizes, such as the sizes of
  /// the icons.
  sizes(className: 'Sizes', base: 'BaseSizes'),

  /// `spacing.g.dart`: `Spacing`, the spaces.
  spacing(className: 'Spacing', base: 'BaseSpacing'),

  /// `springs.g.dart`: `Springs`, the springs a motion of the theme names,
  /// when the app gives its own.
  springs(className: 'Springs', base: 'BaseSprings'),

  /// `theme.g.dart`: `Theme`, which holds every part of values.
  theme(className: 'Theme', base: 'BaseTheme'),

  /// `transitions.g.dart`: `Transitions`, how the app moves from one look to
  /// another, such as the change of mode.
  transitions(className: 'Transitions', base: 'BaseTransitions');

  /// The folder of the theme, from the package, which fiber forge writes:
  /// its values and `Theme`.
  static const String folder = 'lib/gen/theme';

  /// The folder where an app kept its theme, written by hand, before fiber
  /// forge generated it in [folder]. `fiber migrate` moves it.
  static const String formerFolder = 'lib/src/common/theme';

  /// The name of the class of the file.
  final String className;

  /// The class of Fiber that [className] extends.
  final String base;

  const ThemePart({required this.className, required this.base});

  /// The name of the file, in snake case, such as `colors.g.dart`.
  String get file => '${name.replaceAllMapped(RegExp('[A-Z]'), (match) => '_${match[0]!.toLowerCase()}')}.g.dart';

  /// The path of the file, from the package, in [folder].
  String get path => '$folder/$file';

  /// Whether the part gives its values in groups, each a class of the app
  /// given by a getter of the part: the groups of colors and the groups of
  /// sizes.
  bool get isGrouped => this == colors || this == sizes;

  /// The part whose file is at [path], from the package, or `null` for
  /// any other file.
  static ThemePart? atPath(String? path) {
    for (final part in values) {
      if (part.path == path) return part;
    }
    return null;
  }

  /// The part of the file [context] analyzes, or `null` when it is not a
  /// file of the theme of `lib/`.
  static ThemePart? of(RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return null;
    final file = context.currentUnit?.file;
    return file == null ? null : atPath(FeatureFolder.pathInPackage(file));
  }

  /// The part whose base [declaration] extends, such as [colors] for
  /// `final class Colors extends BaseColors`, or `null` for any other
  /// class, such as a group of colors. Once the file is resolved, the class
  /// it extends is read through an alias, `typedef Base = BaseColors;`
  /// included.
  static ThemePart? extendedBy(ClassDeclaration declaration) {
    final written = declaration.extendsClause?.superclass;
    if (written == null) return null;
    final resolved = declaration.declaredFragment?.element.supertype?.element.name;
    return _withBase(resolved) ?? _withBase(written.name.lexeme);
  }

  static ThemePart? _withBase(String? base) {
    for (final part in values) {
      if (part.base == base) return part;
    }
    return null;
  }

  /// The class of [unit] that extends [base], or `null` when none does.
  ClassDeclaration? classIn(CompilationUnit unit) => <ClassDeclaration>[
    for (final declaration in unit.declarations)
      if (declaration is ClassDeclaration && extendedBy(declaration) == this) declaration,
  ].firstOrNull;
}
