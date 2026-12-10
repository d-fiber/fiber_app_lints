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
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/theme/hardcoded_theme_value.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/fixes/theme/inside_constant.dart';
import 'package:fiber_app_lints/src/fixes/theme/theme_imports.dart';

/// The quick fix of `no_hardcoded_theme_value`: writes the value of the
/// theme that gives the same number as the one written in the screen, and
/// imports what it reads.
///
/// ```dart
/// const SizedBox(height: 16)          // const Gap.medium()
/// SizedBox(width: 8)                  // Gap.extraSmall(axis: Axis.horizontal)
/// BorderRadius.circular(8)            // BorderRadius.circular(Theme.radii.medium)
/// const Duration(milliseconds: 300)   // Theme.durations.normal
/// ```
///
/// It is not offered for a color or a style of text, whose value cannot be
/// matched, for a number no value of the theme gives, or inside a
/// constant, where a value of `Theme` cannot be read.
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
    final creation = node.thisOrAncestorOfType<InstanceCreationExpression>();
    final value = creation == null ? null : HardcodedThemeValue.of(creation);
    final current = resourceProvider.getFile(file);
    final package = FeatureFolder.packageOf(current);
    final name = package == null ? null : value?.nameIn(package);
    if (creation == null || value == null || package == null || name == null) return;
    final context = package.provider.pathContext;
    final imports = ThemeImports(unit: unitResult.unit, file: current);
    final SourceRange range;
    final String importPath;
    if (value.kind == HardcodedKind.gap) {
      _written = value.isHorizontal ? 'Gap.$name(axis: Axis.horizontal)' : 'Gap.$name()';
      range = SourceRange(creation.constructorName.offset, creation.end - creation.constructorName.offset);
      importPath = widgetsPath;
    } else {
      if (insideConstant(creation)) return;
      _written = 'Theme.${value.part.name}.$name';
      final literal = value.literal;
      range = literal == null
          ? SourceRange(creation.offset, creation.length)
          : SourceRange(literal.offset, literal.length);
      importPath = ThemePart.theme.path;
    }
    final keyword = creation.keyword;
    final target = package.provider.getFile(context.joinAll(<String>[package.path, ...importPath.split('/')]));
    await builder.addDartFileEdit(file, (builder) {
      if (value.kind == HardcodedKind.radius && keyword != null) {
        builder.addDeletion(SourceRange(keyword.offset, creation.constructorName.offset - keyword.offset));
      }
      builder.addSimpleReplacement(range, _written);
      imports.add(builder: builder, target: target);
    });
  }
}
