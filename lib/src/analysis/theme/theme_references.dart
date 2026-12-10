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
import 'package:fiber_app_lints/src/analysis/code/code_names.dart';
import 'package:fiber_app_lints/src/analysis/code/lib_uses.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';

/// Whether a class of a file of the theme is named anywhere but in its own
/// declaration, for the quick fixes that remove one: a removal that leaves
/// a reference behind would not compile.
///
/// In the file itself, the references are resolved, so a group another
/// group extends or a getter creates counts; in the other Dart files of
/// `lib/` and `test/`, a name in the code counts, comments and the text of
/// strings left out.
///
/// ```dart
/// ThemeReferences(unit: unit, file: file).namesElsewhere(chartColors); // true when a view reads ChartColors
/// ```
final class ThemeReferences {
  /// The unit that declares the class.
  final CompilationUnit unit;

  /// The file of [unit].
  final File file;

  /// The references of the classes of [unit], in [file].
  const ThemeReferences({required this.unit, required this.file});

  /// Whether [declaration] is named outside its own code.
  bool namesElsewhere(ClassDeclaration declaration) {
    final element = declaration.declaredFragment?.element;
    final name = declaration.namePart.typeName.lexeme;
    final finder = _Finder(element: element, name: name, skipped: declaration);
    unit.accept(finder);
    return finder.isFound || namedInOtherFiles(name);
  }

  /// Whether a Dart file of `lib/` or `test/` other than [file] writes
  /// [name] in its code.
  bool namedInOtherFiles(String name) {
    final package = FeatureFolder.packageOf(file);
    if (package == null) return false;
    final context = package.provider.pathContext;
    for (final folder in const <String>['lib', 'test']) {
      final root = package.provider.getFolder(context.join(package.path, folder));
      if (!root.exists) continue;
      for (final other in LibUses.dartFilesOf(root)) {
        if (other.path == file.path) continue;
        final code = CodeNames.read(other);
        if (code != null && code.contains(name) && CodeNames.of(code).contains(name)) return true;
      }
    }
    return false;
  }
}

/// Finds a reference to a class outside the code of [skipped].
final class _Finder extends RecursiveAstVisitor<void> {
  final ClassElement? element;
  final String name;
  final AstNode skipped;
  bool isFound = false;

  _Finder({required this.element, required this.name, required this.skipped});

  bool _isOutside(AstNode node) => node.offset < skipped.offset || node.offset >= skipped.end;

  bool _refers(Element? found, String written) => element == null ? written == name : found == element;

  @override
  void visitNamedType(NamedType node) {
    if (_isOutside(node) && _refers(node.element, node.name.lexeme)) isFound = true;
    super.visitNamedType(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (_isOutside(node) && node.thisOrAncestorOfType<Comment>() == null && _refers(node.element, node.name)) {
      isFound = true;
    }
    super.visitSimpleIdentifier(node);
  }
}
