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

import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/theme/generated_widgets.dart';
import 'package:fiber_app_lints/src/analysis/theme/hardcoded_theme_value.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_values.dart';
import 'package:fiber_app_lints/src/fixes/theme/inside_constant.dart';
import 'package:fiber_app_lints/src/fixes/theme/theme_imports.dart';

/// The quick fix of `no_hardcoded_theme_value`: writes the value of the
/// theme that gives the same number as the one written in the screen, and
/// imports what it reads.
///
/// ```dart
/// const SizedBox(height: 16)          // const Gap.medium()
/// SizedBox(width: 8, key: k)          // Gap.extraSmall(key: k, axis: Axis.horizontal)
/// BorderRadius.circular(8)            // BorderRadius.circular(Theme.radii.medium)
/// EdgeInsets.all(16)                  // Theme.layout.page, when the layout gives the same padding
/// const EdgeInsets.all(12)            // EdgeInsets.all(Theme.spacing.small)
/// duration: const Duration(milliseconds: 300) // duration: Theme.durations.normal
/// curve: const Cubic(0.2, 0, 0, 1)    // curve: Theme.easings.standard
/// BorderSide(color: line, width: 1)   // BorderSide(color: line, width: Theme.borders.thin)
/// color.withValues(alpha: 0.38)       // color.withValues(alpha: Theme.opacities.disabled)
/// Icon.heart(size: 32)                // Icon.heart(size: Theme.sizes.icon.large)
/// ```
///
/// A file that imports `theme.dart` with a prefix gets it, `th.Theme`. It is
/// not offered for a color, a style of text, a change of mode or a shadow,
/// whose value cannot be matched, for a number no value of the theme gives, inside a constant,
/// where a value of `Theme` cannot be read, or for a `Gap` whose
/// constructor `fiber build` has not generated yet.
final class UseThemeValue extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind('fiber.fix.useThemeValue', DartFixKindPriority.standard, "Use '{0}'");

  /// The generated widgets of an app, `Gap` among them, from the package.
  static const String widgetsPath = 'lib/gen/widgets/widgets.g.dart';
  String _written = '';

  /// The fix for the diagnostic of [context].
  UseThemeValue({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  List<String> get fixArguments => <String>[_written];

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final value = _valueAt(node);
    final current = resourceProvider.getFile(file);
    final package = FeatureFolder.packageOf(current);
    if (value == null || package == null) return;
    final written = value.node;
    final content = unitResult.content;
    final context = package.provider.pathContext;
    final imports = ThemeImports(unit: unitResult.unit, file: current);
    final SourceRange range;
    final File target;
    switch (value.kind) {
      case HardcodedKind.gap:
        final name = value.nameIn(package);
        if (name == null || !GeneratedWidgets.of(package).constructorsOf('Gap').contains(name)) return;
        target = package.provider.getFile(context.joinAll(<String>[package.path, ...widgetsPath.split('/')]));
        final start = written is InstanceCreationExpression ? written.constructorName.offset : written.offset;
        range = SourceRange(start, written.end - start);
        _written = value.gapOf(name: name, content: content, prefix: imports.prefixOf(target));
      case HardcodedKind.duration:
        final name = value.nameIn(package);
        if (name == null || insideConstant(written)) return;
        target = _theme(package);
        range = SourceRange(written.offset, written.length);
        _written = '${imports.prefixOf(target)}Theme.durations.$name';
      case HardcodedKind.padding when value.layoutNameIn(package) != null:
        if (insideConstant(written)) return;
        target = _theme(package);
        range = SourceRange(written.offset, written.length);
        _written = '${imports.prefixOf(target)}Theme.layout.${value.layoutNameIn(package)}';
      case HardcodedKind.easing:
        final name = value.easingNameIn(package);
        if (name == null || insideConstant(written)) return;
        target = _theme(package);
        range = SourceRange(written.offset, written.length);
        _written = '${imports.prefixOf(target)}Theme.easings.$name';
      case HardcodedKind.radius ||
          HardcodedKind.padding ||
          HardcodedKind.border ||
          HardcodedKind.opacity ||
          HardcodedKind.iconSize:
        final names = value.namesIn(package);
        if (insideConstant(written) || !_givesEveryNumber(value: value, names: names)) return;
        target = _theme(package);
        range = SourceRange(written.offset, written.length);
        _written = value.writtenWith(names: names, prefix: imports.prefixOf(target), content: content);
      case HardcodedKind.color || HardcodedKind.textStyle || HardcodedKind.transition || HardcodedKind.shadow:
        return;
    }
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(range, _written);
      imports.add(builder: builder, target: target);
    });
  }

  /// The value reported at [node]: the nearest expression that holds it,
  /// such as the `BorderRadius.all` a `Radius.circular` is the radius of,
  /// within the statement or the member of [node].
  static HardcodedThemeValue? _valueAt(AstNode node) {
    for (AstNode? current = node; current != null; current = current.parent) {
      if (current is Statement || current is ClassMember || current is CompilationUnitMember) return null;
      if (current is Expression) {
        final value = HardcodedThemeValue.of(current);
        if (value != null) return value;
      }
    }
    return null;
  }

  File _theme(Folder package) => package.provider.getFile(
    package.provider.pathContext.joinAll(<String>[package.path, ...ThemePart.theme.path.split('/')]),
  );

  /// Whether a value of the theme gives each number of [value] but its
  /// zeros.
  static bool _givesEveryNumber({required HardcodedThemeValue value, required List<String?> names}) {
    for (var index = 0; index < names.length; index++) {
      if (names[index] == null && ThemeValues.numberIn(value.literals[index]) != 0) return false;
    }
    return names.any((name) => name != null);
  }
}
