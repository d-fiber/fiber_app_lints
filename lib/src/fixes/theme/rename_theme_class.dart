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
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/code/code_names.dart';
import 'package:fiber_app_lints/src/analysis/code/lib_uses.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_class_naming.dart';

/// The quick fix of `theme_class_naming`: renames the class of the theme
/// to the name the rule gives, and every reference to it in the Dart files
/// of `lib/` and `test/`.
///
/// ```dart
/// final class AppColors extends FiberColors { ... } // final class Colors extends FiberColors
/// static const AppColors colors = AppColors();      // static const Colors colors = Colors();
/// /// See [AppColors].                              // /// See [Colors].
/// ```
///
/// Each file is resolved, so only what names this class changes: another
/// class of the same name elsewhere, a variable or a word in a string stay
/// as they are. The fix is not offered when the rule has no name to give,
/// or when the name is already taken where the class is declared, such as
/// a second `FeedbackColors`. It changes several files, so `fiber fix`
/// leaves it to the editor.
final class RenameThemeClass extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind('fiber.fix.renameThemeClass', DartFixKindPriority.standard, "Rename to '{0}'");
  String _name = '';

  /// The fix for the diagnostic of [context].
  RenameThemeClass({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  List<String> get fixArguments => <String>[_name];

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    if (applyingBulkFixes) return;
    final declaration = node.thisOrAncestorOfType<ClassDeclaration>();
    final element = declaration?.declaredFragment?.element;
    final current = resourceProvider.getFile(file);
    final part = ThemePart.atPath(FeatureFolder.pathInPackage(current));
    final package = FeatureFolder.packageOf(current);
    if (declaration == null || element == null || part == null || package == null) return;
    final expected = ThemeClassNaming.expectedNameOf(declaration: declaration, part: part)?.name;
    if (expected == null || isTaken(library: element.library, name: expected)) return;
    _name = expected;
    final old = declaration.namePart.typeName.lexeme;
    final context = package.provider.pathContext;
    for (final folder in const <String>['lib', 'test']) {
      final root = package.provider.getFolder(context.join(package.path, folder));
      if (!root.exists) continue;
      for (final dart in LibUses.dartFilesOf(root)) {
        final code = dart.path == file ? unitResult.content : CodeNames.read(dart);
        if (code == null || !code.contains(old)) continue;
        final unit = dart.path == file ? unitResult : await unitResult.session.getResolvedUnit(dart.path);
        if (unit is! ResolvedUnitResult) continue;
        final offsets = referencesOf(unit: unit.unit, element: element);
        if (offsets.isEmpty) continue;
        await builder.addDartFileEdit(dart.path, (builder) {
          for (final offset in offsets) {
            builder.addSimpleReplacement(SourceRange(offset, old.length), expected);
          }
        });
      }
    }
  }

  /// Whether [name] already names something [library] declares or
  /// imports, which the renamed class would clash with or hide.
  static bool isTaken({required LibraryElement library, required String name}) {
    final found = library.firstFragment.scope.lookup(name);
    return found.getter != null || found.setter != null;
  }

  /// The offsets of the names in [unit] that refer to [element]: its
  /// declaration, its constructors, its types, its static reads and the
  /// references of the doc comments.
  static List<int> referencesOf({required CompilationUnit unit, required ClassElement element}) {
    final finder = _References(element);
    unit.accept(finder);
    return finder.offsets;
  }
}

/// Finds the names that refer to one class.
final class _References extends RecursiveAstVisitor<void> {
  final ClassElement element;
  final List<int> offsets = <int>[];

  _References(this.element);

  void _add(int offset) {
    if (!offsets.contains(offset)) offsets.add(offset);
  }

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    if (node.declaredFragment?.element == element) _add(node.namePart.typeName.offset);
    super.visitClassDeclaration(node);
  }

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    final typeName = node.typeName;
    if (typeName != null && node.declaredFragment?.element.enclosingElement == element) _add(typeName.offset);
    super.visitConstructorDeclaration(node);
  }

  @override
  void visitNamedType(NamedType node) {
    if (node.element == element) _add(node.name.offset);
    super.visitNamedType(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.element == element) _add(node.offset);
    super.visitSimpleIdentifier(node);
  }
}
