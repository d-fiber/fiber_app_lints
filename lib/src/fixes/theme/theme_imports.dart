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
import 'package:analyzer/file_system/file_system.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_dart.dart';

/// The imports the quick fixes of the theme add, such as
/// `src/common/theme/theme.dart` for `Theme`, written as the app writes
/// them: a path relative to the file, among its other relative imports in
/// the order of `directives_ordering`.
///
/// ```dart
/// ThemeImports(unit: unit, file: file).add(builder: builder, target: themeFile);
/// // import '../../common/theme/theme.dart';
/// ```
final class ThemeImports {
  /// The unit the import is added to.
  final CompilationUnit unit;

  /// The file of [unit].
  final File file;

  /// The imports of [unit], in [file].
  const ThemeImports({required this.unit, required this.file});

  /// Whether [unit] is [target] or already imports it.
  bool hasAccessTo(File target) =>
      target.path == file.path ||
      unit.directives.whereType<ImportDirective>().any(
        (directive) => directive.libraryImport?.importedLibrary?.firstFragment.source.fullName == target.path,
      );

  /// Adds an import of [target] to [builder], unless [unit] already has
  /// access to it.
  void add({required DartFileEditBuilder builder, required File target}) {
    if (hasAccessTo(target)) return;
    final context = file.provider.pathContext;
    final uri = context.split(context.relative(target.path, from: file.parent.path)).join('/');
    final imports = unit.directives.whereType<ImportDirective>().toList();
    final relative = <ImportDirective>[
      for (final directive in imports)
        if (!(directive.uri.stringValue ?? '').contains(':')) directive,
    ];
    final next = relative.where((directive) => (directive.uri.stringValue ?? '').compareTo(uri) > 0).firstOrNull;
    final line = "import '$uri';";
    if (next != null) {
      builder.addSimpleInsertion(next.offset, '$line\n');
    } else if (relative.isNotEmpty) {
      builder.addSimpleInsertion(relative.last.end, '\n$line');
    } else if (imports.isNotEmpty) {
      builder.addSimpleInsertion(imports.last.end, '\n\n$line');
    } else {
      builder.addSimpleInsertion(unit.declarations.firstOrNull?.offset ?? 0, '$line\n\n');
    }
  }
}
