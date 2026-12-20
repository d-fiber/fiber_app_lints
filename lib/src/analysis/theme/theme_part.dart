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
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';

/// A file of the theme of an app and the class it holds, as `fiber create`
/// writes them: the values in `lib/src/common/theme/`, and the styles of the
/// widgets, which fiber forge generates from them, in
/// `lib/gen/widgets/styles/`.
///
/// The rules of the theme read a file through its part, so they agree on
/// what each file holds and on how a screen reads it:
///
/// ```dart
/// final part = ThemePart.of(context); // ThemePart.spacing for spacing.dart
/// part?.className; // Spacing
/// part?.base; // BaseSpacing
/// ```
enum ThemePart {
  /// `borders.dart`: `Borders`, the widths of the borders.
  borders(className: 'Borders', base: 'BaseBorders'),

  /// `buttons.g.dart`, in [stylesFolder]: `Buttons`, the styles `Button`
  /// and `IconButton` are built on, when the app has any.
  buttons(className: 'Buttons', base: 'BaseButtons'),

  /// `checkboxes.g.dart`, in [stylesFolder]: `Checkboxes`, the styles
  /// `Checkbox` is built on, when the app has any.
  checkboxes(className: 'Checkboxes', base: 'BaseCheckboxes'),

  /// `colors.dart`: `Colors`, and its groups of colors.
  colors(className: 'Colors', base: 'BaseColors'),

  /// `durations.dart`: `Durations`, the durations of the animations.
  durations(className: 'Durations', base: 'BaseDurations'),

  /// `easings.dart`: `Easings`, the curves of the animations.
  easings(className: 'Easings', base: 'BaseEasings'),

  /// `fonts.dart`: `Fonts`, the styles of text.
  fonts(className: 'Fonts', base: 'BaseFonts'),

  /// `interaction.dart`: `Interaction`, the colors of a press, a hover, a
  /// focus, and the sizes of what the user touches.
  interaction(className: 'Interaction', base: 'BaseInteraction'),

  /// `layout.dart`: `Layout`, the paddings and the other measures that
  /// place the content on a screen.
  layout(className: 'Layout', base: 'BaseLayout'),

  /// `opacities.dart`: `Opacities`, the opacities, from 0 to 1.
  opacities(className: 'Opacities', base: 'BaseOpacities'),

  /// `radii.dart`: `Radii`, the radii of the corners.
  radii(className: 'Radii', base: 'BaseRadii'),

  /// `radios.g.dart`, in [stylesFolder]: `Radios`, the styles `Radio` is
  /// built on, when the app has any.
  radios(className: 'Radios', base: 'BaseRadios'),

  /// `segmented_controls.g.dart`, in [stylesFolder]: `SegmentedControls`,
  /// the styles `SegmentedControl` is built on, when the app has any.
  segmentedControls(className: 'SegmentedControls', base: 'BaseSegmentedControls'),

  /// `shadows.dart`: `Shadows`, the shadows, each a list of `BoxShadow`.
  shadows(className: 'Shadows', base: 'BaseShadows'),

  /// `sizes.dart`: `Sizes`, and its groups of sizes, such as the sizes of
  /// the icons.
  sizes(className: 'Sizes', base: 'BaseSizes'),

  /// `spacing.dart`: `Spacing`, the spaces.
  spacing(className: 'Spacing', base: 'BaseSpacing'),

  /// `springs.dart`: `Springs`, the springs a motion of the theme names,
  /// when the app gives its own.
  springs(className: 'Springs', base: 'BaseSprings'),

  /// `surfaces.g.dart`, in [stylesFolder]: `Surfaces`, the styles
  /// `Pressable` and `Bounceable` are built on, when the app has any.
  surfaces(className: 'Surfaces', base: 'BaseSurfaces'),

  /// `switches.g.dart`, in [stylesFolder]: `Switches`, the styles `Switch`
  /// is built on, when the app has any.
  switches(className: 'Switches', base: 'BaseSwitches'),

  /// `theme.dart`: `Theme`, which holds every part of values.
  theme(className: 'Theme', base: 'BaseTheme'),

  /// `transitions.dart`: `Transitions`, how the app moves from one look to
  /// another, such as the change of mode.
  transitions(className: 'Transitions', base: 'BaseTransitions');

  /// The folder of the theme, from the package: its values and `Theme`.
  static const String folder = 'lib/src/common/theme';

  /// The folder of the styles of the widgets, from the package, which
  /// fiber forge generates from the values of the theme. `Theme` does not
  /// hold them: the generated widgets read them here, so that `lib/gen/`
  /// imports the theme and the theme never imports `lib/gen/widgets/`.
  static const String stylesFolder = 'lib/gen/widgets/styles';

  /// The name of the class of the file.
  final String className;

  /// The class of Fiber that [className] extends.
  final String base;

  const ThemePart({required this.className, required this.base});

  /// The name of the file, such as `colors.dart`, in snake case, such as
  /// `segmented_controls.g.dart`, which ends with `.g.dart` for a style.
  String get file => '$_snakeName${isStyle ? '.g.dart' : '.dart'}';

  /// The name the part held in [folder] before its styles moved to
  /// [stylesFolder], such as `buttons.dart`.
  String get formerFile => '$_snakeName.dart';

  /// The path of the file, from the package: in [stylesFolder] for a style,
  /// in [folder] for any other part.
  String get path => '${isStyle ? stylesFolder : folder}/$file';

  /// Whether the part holds the styles of generated widgets, one of
  /// [styles], generated in [stylesFolder].
  bool get isStyle => styles.contains(this);

  /// The name of the part in snake case, such as `segmented_controls`.
  String get _snakeName => name.replaceAllMapped(RegExp('[A-Z]'), (match) => '_${match[0]!.toLowerCase()}');

  /// The parts every `Theme` holds, every part but [theme] and the
  /// [optional] ones, in the order `fiber create` writes them and
  /// `BaseTheme` takes them.
  static const List<ThemePart> held = <ThemePart>[
    colors,
    fonts,
    interaction,
    spacing,
    radii,
    borders,
    shadows,
    opacities,
    sizes,
    durations,
    easings,
    layout,
    transitions,
  ];

  /// The part a `Theme` holds when the app has it: [springs].
  static const List<ThemePart> optional = <ThemePart>[springs];

  /// The styles of the generated widgets, in [stylesFolder], which `Theme`
  /// does not hold: [surfaces], [buttons] and the controls, [switches],
  /// [checkboxes], [radios] and [segmentedControls].
  static const List<ThemePart> styles = <ThemePart>[surfaces, buttons, switches, checkboxes, radios, segmentedControls];

  /// The style whose former file, in [folder], is [path], such as
  /// [buttons] for `lib/src/common/theme/buttons.dart`, or `null` for any
  /// other file.
  static ThemePart? formerStyleAt(String? path) {
    for (final part in styles) {
      if ('$folder/${part.formerFile}' == path) return part;
    }
    return null;
  }

  /// Whether the values of the part are a scale, smallest first: the
  /// spaces, the radii, the widths of the borders and the durations.
  bool get isScale => this == durations || this == radii || this == spacing || this == borders;

  /// Whether the part gives its values in groups, each a class of the app
  /// given by a getter of the part: the groups of colors and the groups of
  /// sizes.
  bool get isGrouped => this == colors || this == sizes;

  /// Whether the file of the part holds scales, smallest first: the class
  /// of a scale part, or each group of sizes, such as the sizes of the
  /// icons from `small` to `large`.
  bool get isScaled => isScale || this == sizes;

  /// The classes of [unit] that hold a scale of the part: the class of the
  /// part when it [isScale], the groups of the sizes, none for any other
  /// part.
  List<ClassDeclaration> scalesIn(CompilationUnit unit) {
    if (isScale) return <ClassDeclaration>[?classIn(unit)];
    if (this != sizes) return const <ClassDeclaration>[];
    return <ClassDeclaration>[
      for (final declaration in unit.declarations)
        if (declaration is ClassDeclaration &&
            extendedBy(declaration) == null &&
            declaration.namePart.typeName.lexeme != className)
          declaration,
    ];
  }

  /// The part whose file is at [path], from the package, or `null` for
  /// any other file.
  static ThemePart? atPath(String? path) {
    for (final part in values) {
      if (part.path == path) return part;
    }
    return null;
  }

  /// The part of the file [context] analyzes, or `null` when it is not a
  /// file of the theme of `lib/`, or is a generated style, which the rules
  /// never read.
  static ThemePart? of(RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return null;
    final file = context.currentUnit?.file;
    final part = file == null ? null : atPath(FeatureFolder.pathInPackage(file));
    return part == null || part.isStyle ? null : part;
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

/// Visits a file of the theme with the visitor a rule makes for its part.
///
/// The file a rule analyzes is known only once its unit is visited, so a
/// rule of the theme registers this visitor, which works out the part of
/// the file, then walks the whole unit with the visitor of the rule:
///
/// ```dart
/// registry.addCompilationUnit(
///   this,
///   ThemeUnitVisitor(context: context, visitorFor: (part) => part.isScale ? _Visitor(rule: this, part: part) : null),
/// );
/// ```
final class ThemeUnitVisitor extends SimpleAstVisitor<void> {
  /// The context of the rule, which gives the file analyzed.
  final RuleContext context;

  /// The visitor of a file of a part, or `null` when the rule does not
  /// read that part.
  final AstVisitor<void>? Function(ThemePart part) visitorFor;

  /// The visitor of the files of the theme [context] analyzes.
  ThemeUnitVisitor({required this.context, required this.visitorFor});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final part = ThemePart.of(context);
    final visitor = part == null ? null : visitorFor(part);
    if (visitor == null) return;
    node.accept(DelegatingAstVisitor<void>(<AstVisitor<void>>[visitor]));
  }
}
