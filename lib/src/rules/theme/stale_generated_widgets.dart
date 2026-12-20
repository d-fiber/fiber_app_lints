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
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/theme/generated_widgets.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';

/// A warning on `Theme`, in `theme.dart`, when the widgets `fiber build`
/// generated from it in `lib/gen/widgets/` no longer match it.
///
/// `Gap` and `Separator` have a constructor for each space of the theme,
/// `Text`, `RichText` and `LinkText` one for each style of the fonts, and
/// they read their colors from it. `Separator` draws its line in the first
/// width of the borders, and `Icon` draws at the `standard` size of the
/// group of icon sizes, when the theme has them. When `Theme` still holds
/// its surfaces, `Pressable` and `Bounceable` take them: the getter
/// `pressable` styles `Pressable(...)`, `bounceable` styles
/// `Bounceable(...)`, and every other getter, such as `card`, gives both a
/// constructor of its name; the surfaces fiber forge generates in
/// `lib/gen/widgets/styles/` are written with their widgets, and are not
/// compared. A value added to the theme has no
/// widget until the next build, and a value renamed or removed leaves a
/// generated file that reads it and no longer compiles:
///
/// ```dart
/// double get gutter => 20; // added: Gap.gutter() does not exist yet
/// // double get huge => 40; removed: gap.g.dart still reads Theme.spacing.huge
/// ```
///
/// The values are read as the generator reads them: the public getters of
/// the spacing that give a `double` and of the fonts that give a
/// `TextStyle`, those Fiber declares included, and none marked
/// `@internal`, `@protected` or `@visibleForTesting`. Every chain the
/// generated files read from `Theme`, such as `Theme.colors.action.link`,
/// must still exist, and a `Separator` or an `Icon` generated before the
/// theme had borders or icon sizes is stale too. An app whose widgets are
/// not generated yet is left to `fiber doctor`.
///
/// In the editor, the warning is computed when `theme.dart` is analyzed:
/// after `fiber build`, it stays until `theme.dart` is edited or the
/// analysis restarts. `dart analyze` always reads the current files.
final class StaleGeneratedWidgets extends AnalysisRule {
  /// The diagnostic: `{0}` is what no longer matches.
  static const LintCode code = LintCode(
    'stale_generated_widgets',
    'The generated widgets no longer match the theme: {0}.',
    correctionMessage: 'Run fiber build.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The most differences the message names.
  static const int _shown = 3;

  /// The class of Fiber the surfaces of a theme extend.
  static const String _surfacesBase = 'BaseSurfaces';

  /// The widgets built on the surfaces, each with the getter that styles
  /// its unnamed constructor.
  static const Map<String, String> _surfaceWidgets = <String, String>{
    'Pressable': 'pressable',
    'Bounceable': 'bounceable',
  };

  /// The rule, as the plugin registers it.
  StaleGeneratedWidgets()
    : super(name: 'stale_generated_widgets', description: 'The generated widgets match the theme they are built from.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addClassDeclaration(this, _Visitor(rule: this, context: context));
  }

  /// What the generated [widgets] miss or still hold, compared with
  /// [theme], the class `Theme`: one line for each difference.
  static List<String> differencesOf({required ClassElement theme, required GeneratedWidgets widgets}) {
    final differences = <String>[];
    final spacing = _partOf(theme: theme, part: ThemePart.spacing);
    final fonts = _partOf(theme: theme, part: ThemePart.fonts);
    if (spacing != null) {
      final spaces = _valuesOf(type: spacing.type, isWanted: (type) => type.isDartCoreDouble);
      for (final widget in const <String>['Gap', 'Separator']) {
        differences.addAll(_compare(widget: widget, values: spaces, widgets: widgets));
      }
    }
    if (fonts != null) {
      final styles = _valuesOf(type: fonts.type, isWanted: _isTextStyle);
      for (final widget in const <String>['Text', 'RichText', 'LinkText']) {
        differences.addAll(_compare(widget: widget, values: styles, widgets: widgets));
      }
    }
    final name = theme.name;
    if (name == null) return differences;
    final reads = widgets.readsFrom(name);
    final thickness = _thinnestBorderOf(theme);
    if (thickness != null && widgets.declares('Separator') && !_reads(reads: reads, chain: thickness)) {
      differences.add('Separator does not draw its line in $name.${thickness.join('.')}');
    }
    final iconSize = _iconSizeOf(theme);
    if (iconSize != null && widgets.declares('Icon') && !_reads(reads: reads, chain: iconSize)) {
      differences.add('Icon does not draw at $name.${iconSize.join('.')}');
    }
    differences.addAll(_surfaceDifferencesOf(theme: theme, name: name, reads: reads, widgets: widgets));
    for (final chain in reads) {
      if (!_resolves(theme: theme, chain: chain)) {
        final line = '$name.${chain.join('.')}, read by a generated widget, does not exist';
        if (!differences.contains(line)) differences.add(line);
      }
    }
    return differences;
  }

  /// What `Pressable` and `Bounceable` miss or still hold, compared with
  /// the surfaces of [theme]: the getter `pressable` styles `Pressable`,
  /// `bounceable` styles `Bounceable`, and every other getter gives both a
  /// constructor of its name.
  static List<String> _surfaceDifferencesOf({
    required ClassElement theme,
    required String name,
    required List<List<String>> reads,
    required GeneratedWidgets widgets,
  }) {
    final surfaces = _fieldExtending(theme: theme, base: _surfacesBase);
    if (surfaces == null) return const <String>[];
    final part = surfaces.name;
    final getters = _valuesOf(type: surfaces.type, isWanted: _isSurfaceStyle);
    final differences = <String>[];
    for (final MapEntry(key: widget, value: own) in _surfaceWidgets.entries) {
      final named = <String>[
        for (final getter in getters)
          if (!_surfaceWidgets.containsValue(getter)) getter,
      ];
      differences.addAll(_compare(widget: widget, values: named, widgets: widgets));
      final chain = <String>[?part, own];
      if (part != null && getters.contains(own) && widgets.declares(widget) && !_reads(reads: reads, chain: chain)) {
        differences.add('$widget does not take $name.${chain.join('.')}');
      }
    }
    return differences;
  }

  static List<String> _compare({
    required String widget,
    required List<String> values,
    required GeneratedWidgets widgets,
  }) {
    if (!widgets.declares(widget)) return const <String>[];
    final constructors = widgets.constructorsOf(widget);
    return <String>[
      for (final value in values)
        if (!constructors.contains(value)) '$widget has no constructor $widget.$value',
      for (final constructor in constructors)
        if (!values.contains(constructor)) '$widget.$constructor has no value in the theme',
    ];
  }

  /// The chain of the first width of the borders of [theme], such as
  /// `[borders, thin]`, or `null` when it has none.
  static List<String>? _thinnestBorderOf(ClassElement theme) {
    final borders = _partOf(theme: theme, part: ThemePart.borders);
    final name = borders?.name;
    if (borders == null || name == null) return null;
    final widths = _valuesOf(type: borders.type, isWanted: (type) => type.isDartCoreDouble);
    return widths.isEmpty ? null : <String>[name, widths.first];
  }

  /// The chain of the `standard` size of the group of icon sizes of
  /// [theme], such as `[sizes, icon, standard]`, or `null` when it has
  /// none.
  static List<String>? _iconSizeOf(ClassElement theme) {
    final sizes = _partOf(theme: theme, part: ThemePart.sizes);
    final name = sizes?.name;
    final type = sizes?.type;
    if (name == null || type is! InterfaceType) return null;
    for (InterfaceElement? element = type.element; element != null; element = element.supertype?.element) {
      for (final getter in element.getters) {
        final returned = getter.returnType;
        final group = getter.name;
        if (getter.isStatic || group == null || returned is! InterfaceType) continue;
        final isIconSizes = returned.allSupertypes.any((supertype) => supertype.element.name == 'FamilyIconSizes');
        if (isIconSizes) return <String>[name, group, 'standard'];
      }
    }
    return null;
  }

  /// Whether [reads] hold [chain].
  static bool _reads({required List<List<String>> reads, required List<String> chain}) =>
      reads.any((read) => read.join('.') == chain.join('.'));

  /// The static field of [theme] that holds [part].
  static FieldElement? _partOf({required ClassElement theme, required ThemePart part}) =>
      _fieldExtending(theme: theme, base: part.base);

  /// The static field of [theme] whose class is or extends [base].
  static FieldElement? _fieldExtending({required ClassElement theme, required String base}) {
    for (final field in theme.fields) {
      final type = field.type;
      if (!field.isStatic || type is! InterfaceType) continue;
      final names = <String?>[type.element.name, for (final supertype in type.allSupertypes) supertype.element.name];
      if (names.contains(base)) return field;
    }
    return null;
  }

  static bool _isSurfaceStyle(DartType type) => type is InterfaceType && type.element.name == 'SurfaceStyle';

  /// The names of the public getters of [type] and of the classes it
  /// extends whose type [isWanted] accepts, as the generator reads them.
  static List<String> _valuesOf({required DartType type, required bool Function(DartType type) isWanted}) {
    final names = <String>[];
    if (type is! InterfaceType) return names;
    for (InterfaceElement? element = type.element; element != null; element = element.supertype?.element) {
      for (final getter in element.getters) {
        final name = getter.name;
        final metadata = getter.metadata;
        if (name == null || getter.isStatic || getter.isPrivate || names.contains(name)) continue;
        if (metadata.hasInternal || metadata.hasProtected || metadata.hasVisibleForTesting) continue;
        if (isWanted(getter.returnType)) names.add(name);
      }
    }
    return names;
  }

  /// Whether [chain], read from [theme], leads to a getter or a method at
  /// each step, until a step leaves the types it can follow.
  static bool _resolves({required ClassElement theme, required List<String> chain}) {
    final first = theme.getField(chain.first);
    if (first == null) return theme.getMethod(chain.first) != null || theme.getGetter(chain.first) != null;
    var type = first.type;
    for (final name in chain.skip(1)) {
      if (type is! InterfaceType) return true;
      final getter = _getterOf(type: type, name: name);
      if (getter == null) return _hasMethod(type: type, name: name);
      type = getter.returnType;
    }
    return true;
  }

  static GetterElement? _getterOf({required InterfaceType type, required String name}) {
    final own = type.getGetter(name);
    if (own != null) return own;
    for (final supertype in type.allSupertypes) {
      final getter = supertype.getGetter(name);
      if (getter != null) return getter;
    }
    return null;
  }

  static bool _hasMethod({required InterfaceType type, required String name}) =>
      type.getMethod(name) != null || type.allSupertypes.any((supertype) => supertype.getMethod(name) != null);

  static bool _isTextStyle(DartType type) =>
      type is InterfaceType && type.element.name == 'TextStyle' && FlutterElement.isFlutter(type.element);

  /// The first few [differences], and how many more there are.
  static String shown(List<String> differences) {
    final first = differences.take(_shown).join('; ');
    final more = differences.length - _shown;
    return more > 0 ? '$first; and $more more' : first;
  }
}

/// Reports the class `Theme` when the generated widgets do not match it.
final class _Visitor extends SimpleAstVisitor<void> {
  final StaleGeneratedWidgets rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final element = node.declaredFragment?.element;
    final file = context.currentUnit?.file;
    if (element is! ClassElement || file == null || ThemePart.extendedBy(node) != ThemePart.theme) return;
    final package = FeatureFolder.packageOf(file);
    if (package == null || FeatureFolder.pathInPackage(file) != ThemePart.theme.path) return;
    final widgets = GeneratedWidgets.of(package);
    if (!widgets.isExisting) return;
    final differences = StaleGeneratedWidgets.differencesOf(theme: element, widgets: widgets);
    if (differences.isEmpty) return;
    rule.reportAtToken(node.namePart.typeName, arguments: <Object>[StaleGeneratedWidgets.shown(differences)]);
  }
}
