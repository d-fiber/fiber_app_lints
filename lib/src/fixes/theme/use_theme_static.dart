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
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/fixes/theme/inside_constant.dart';
import 'package:fiber_app_lints/src/fixes/theme/theme_imports.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_static_access.dart';

/// The quick fix of `theme_static_access`: reads the class of the theme
/// through `Theme` instead of creating it, and imports `theme.dart` when
/// the file does not.
///
/// ```dart
/// const Colors().action.primary  // Theme.colors.action.primary
/// const FeedbackColors().error   // Theme.colors.feedback.error
/// ```
///
/// Inside a constant, such as `const Text('Hi', style: ...)`, a value of
/// `Theme` cannot be read, so the fix is not offered.
final class UseThemeStatic extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind('fiber.fix.useThemeStatic', DartFixKindPriority.standard, "Read '{0}'");
  String _read = '';

  /// The fix for the diagnostic of [context].
  UseThemeStatic({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  List<String> get fixArguments => <String>[_read];

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final creation = node.thisOrAncestorOfType<InstanceCreationExpression>();
    final element = creation?.constructorName.type.element;
    if (creation == null || element is! InterfaceElement || insideConstant(creation)) return;
    final part = ThemeStaticAccess.partOf(element);
    final read = part == null ? null : ThemeStaticAccess.readOf(element: element, part: part);
    final current = resourceProvider.getFile(file);
    final package = FeatureFolder.packageOf(current);
    if (read == null || package == null) return;
    _read = read;
    final context = package.provider.pathContext;
    final theme = package.provider.getFile(context.joinAll(<String>[package.path, ...ThemePart.theme.path.split('/')]));
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(SourceRange(creation.offset, creation.length), read);
      ThemeImports(unit: unitResult.unit, file: current).add(builder: builder, target: theme);
    });
  }
}
