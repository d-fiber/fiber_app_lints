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
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/fixes/removed_lines.dart';
import 'package:fiber_app_lints/src/fixes/theme/inside_constant.dart';
import 'package:fiber_app_lints/src/fixes/theme/theme_imports.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_static_access.dart';

/// The quick fix of `theme_static_access`: reads the class of the theme
/// through `Theme` instead of creating it, and imports `theme.g.dart` when
/// the file does not.
///
/// ```dart
/// const Colors().action.primary  // Theme.colors.action.primary
/// const FeedbackColors().error   // Theme.colors.feedback.error
/// ```
///
/// A file that imports `theme.g.dart` with a prefix gets it, `th.Theme`.
/// The import of the file of the part, such as `colors.g.dart`, goes once
/// nothing else reads it, or becomes the import of `theme.g.dart`. Inside a constant,
/// such as `const Text('Hi', style: ...)` or a default value, a group of
/// colors cannot be read, so the fix is not offered there; a part can,
/// since `Theme.colors` is itself a constant. A tear-off, `Colors.new`, is
/// left to the author.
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
    final element = creation == null ? null : ThemeStaticAccess.createdBy(creation);
    if (creation == null || element == null) return;
    final part = ThemeStaticAccess.partOf(element: element);
    final read = part == null ? null : ThemeStaticAccess.readOf(element: element, part: part);
    final current = resourceProvider.getFile(file);
    final package = FeatureFolder.packageOf(current);
    if (part == null || read == null || package == null) return;
    if (insideConstant(creation) && !ThemeStaticAccess.isPart(element: element, part: part)) return;
    final context = package.provider.pathContext;
    final theme = package.provider.getFile(context.joinAll(<String>[package.path, ...ThemePart.theme.path.split('/')]));
    final partFile = package.provider.getFile(element.firstFragment.libraryFragment.source.fullName);
    final imports = ThemeImports(unit: unitResult.unit, file: current);
    final replaced = SourceRange(creation.offset, creation.length);
    final partImport = imports.importOf(partFile);
    final isPartImportLeft = partImport != null && !imports.isUsedOutside(directive: partImport, replaced: replaced);
    final isThemeReachable = imports.hasAccessTo(theme);
    final prefix = isThemeReachable
        ? imports.prefixOf(theme)
        : isPartImportLeft
        ? imports.prefixOf(partFile)
        : '';
    _read = '$prefix$read';
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(replaced, _read);
      if (isPartImportLeft && isThemeReachable) {
        builder.addDeletion(removedLines(content: unitResult.content, start: partImport.offset, end: partImport.end));
      } else if (isPartImportLeft) {
        final uri = partImport.uri;
        builder.addSimpleReplacement(SourceRange(uri.offset, uri.length), "'${imports.uriOf(theme)}'");
      } else {
        imports.add(builder: builder, target: theme);
      }
    });
  }
}
