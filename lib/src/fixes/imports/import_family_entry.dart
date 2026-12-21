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
import 'package:fiber_app_lints/src/analysis/project/fiber_app_project.dart';
import 'package:fiber_app_lints/src/fixes/removed_lines.dart';
import 'package:fiber_app_lints/src/rules/imports/family_entry_import.dart';

/// The quick fix of `family_entry_import`: imports the entry library of the
/// family of the app in place of the one of another family.
///
/// ```dart
/// import 'package:fiber_app/desktop.dart'; // before, in a mobile app
/// import 'package:fiber_app/mobile.dart';  // after
/// ```
///
/// When the file already imports the entry library of its family the same
/// way, with the same prefix and no `show` or `hide`, the import of the other family is removed instead, so the file does
/// not import the same library twice.
final class ImportFamilyEntry extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.importFamilyEntry',
    DartFixKindPriority.standard,
    'Import the entry library of the family of the app',
  );

  /// The fix for the diagnostic of [context].
  ImportFamilyEntry({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.automatically;

  @override
  FixKind get fixKind => kind;

  @override
  FixKind get multiFixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final literal = node.thisOrAncestorOfType<StringLiteral>();
    final directive = node.thisOrAncestorOfType<NamespaceDirective>();
    final package = FeatureFolder.packageOf(resourceProvider.getFile(file));
    final family = package == null ? null : FiberAppProject.familyOfPackage(package);
    if (literal == null || directive == null || family == null) return;
    final entry = FamilyEntryImport.entryOf(family);
    final isRemoved =
        identical(literal, directive.uri) &&
        directive.configurations.isEmpty &&
        _hasEntry(directive: directive, entry: entry);
    await builder.addDartFileEdit(file, (builder) {
      if (isRemoved) {
        builder.addDeletion(removedLines(content: unitResult.content, start: directive.offset, end: directive.end));
      } else {
        builder.addSimpleReplacement(SourceRange(literal.offset, literal.length), "'$entry'");
      }
    });
  }

  /// Whether the unit already has a directive of the kind of [directive]
  /// for [entry], with the same prefix and no `show` or `hide`.
  bool _hasEntry({required NamespaceDirective directive, required String entry}) {
    final prefix = directive is ImportDirective ? directive.prefix?.name : null;
    return unitResult.unit.directives.whereType<NamespaceDirective>().any(
      (other) =>
          !identical(other, directive) &&
          (other is ImportDirective) == (directive is ImportDirective) &&
          other.uri.stringValue == entry &&
          other.combinators.isEmpty &&
          (other is ImportDirective ? other.prefix?.name : null) == prefix,
    );
  }
}
