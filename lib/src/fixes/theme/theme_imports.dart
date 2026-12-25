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

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:fiber_lint/fiber_lint.dart';

/// The imports the quick fixes of the theme add, such as
/// `gen/theme/theme.g.dart` for `Theme`, written as the app writes
/// them: a path relative to the file, among its other relative imports in
/// the order of `directives_ordering`.
///
/// A file that imports the target with a prefix, `as th`, keeps its
/// import, and the fix writes the prefix: `th.Theme.colors`.
///
/// ```dart
/// final imports = ThemeImports(unit: unit, file: file);
/// imports.prefixOf(themeFile); // 'th.' after import '...theme.g.dart' as th;
/// imports.add(builder: builder, target: themeFile);
/// // import '../../../gen/theme/theme.g.dart';
/// ```
final class ThemeImports {
  /// The unit the import is added to.
  final CompilationUnit unit;

  /// The file of [unit].
  final File file;

  /// The imports of [unit], in [file].
  const ThemeImports({required this.unit, required this.file});

  /// The import of [target] by [unit], or `null`.
  ImportDirective? importOf(File target) => unit.directives
      .whereType<ImportDirective>()
      .where((directive) => directive.libraryImport?.importedLibrary?.firstFragment.source.fullName == target.path)
      .firstOrNull;

  /// Whether [unit] is [target] or already imports it.
  bool hasAccessTo(File target) => target.path == file.path || importOf(target) != null;

  /// What to write before a name of [target]: its prefix and a dot when
  /// [unit] imports it with one, nothing otherwise.
  String prefixOf(File target) {
    if (target.path == file.path) return '';
    final prefix = importOf(target)?.prefix;
    return prefix == null ? '' : '${prefix.name}.';
  }

  /// The relative URI of [target] from [file], as the app writes it.
  String uriOf(File target) {
    final context = file.provider.pathContext;
    return context.split(context.relative(target.path, from: file.parent.path)).join('/');
  }

  /// The import of [target] to add, none when [unit] already has access
  /// to it.
  List<TextEdit> additionOf(File target) {
    if (hasAccessTo(target)) return const <TextEdit>[];
    final uri = uriOf(target);
    final imports = unit.directives.whereType<ImportDirective>().toList();
    final relative = <ImportDirective>[
      for (final directive in imports)
        if (!(directive.uri.stringValue ?? '').contains(':')) directive,
    ];
    final next = relative.where((directive) => (directive.uri.stringValue ?? '').compareTo(uri) > 0).firstOrNull;
    final line = "import '$uri';";
    final Insertion insertion;
    if (next != null) {
      insertion = Insertion(offset: next.offset, text: '$line\n');
    } else if (relative.isNotEmpty) {
      insertion = Insertion(offset: relative.last.end, text: '\n$line');
    } else if (imports.isNotEmpty) {
      insertion = Insertion(offset: imports.last.end, text: '\n\n$line');
    } else {
      insertion = Insertion(offset: unit.declarations.firstOrNull?.offset ?? 0, text: '$line\n\n');
    }
    return <TextEdit>[insertion];
  }

  /// Whether [unit] reads a name of the library [directive] imports outside
  /// [replaced], the code a quick fix writes again.
  bool isUsedOutside({required ImportDirective directive, required SourceRange replaced}) {
    final library = directive.libraryImport?.importedLibrary;
    if (library == null) return true;
    final finder = _LibraryReads(path: library.firstFragment.source.fullName, replaced: replaced);
    unit.accept(finder);
    return finder.isFound;
  }
}

/// Finds a name of the code that reads a declaration of a library.
final class _LibraryReads extends RecursiveAstVisitor<void> {
  final String path;
  final SourceRange replaced;
  bool isFound = false;

  _LibraryReads({required this.path, required this.replaced});

  bool _isOutside(AstNode node) => node.offset < replaced.offset || node.offset >= replaced.end;

  bool _isOfTheLibrary(String? source) => source == path;

  @override
  void visitNamedType(NamedType node) {
    if (_isOutside(node) && _isOfTheLibrary(node.element?.library?.firstFragment.source.fullName)) isFound = true;
    super.visitNamedType(node);
  }

  /// A name read through the import: a top-level declaration, or a member
  /// of an extension. A member read on a value, `colors.action`, needs no
  /// import.
  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    final owner = element?.enclosingElement;
    if (node.thisOrAncestorOfType<Directive>() == null &&
        _isOutside(node) &&
        (owner is LibraryElement || owner is ExtensionElement) &&
        _isOfTheLibrary(element?.library?.firstFragment.source.fullName)) {
      isFound = true;
    }
    super.visitSimpleIdentifier(node);
  }
}
