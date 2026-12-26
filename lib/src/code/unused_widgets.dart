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
import 'package:analyzer/dart/element/element.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';
import 'package:fiber_app_lints/src/code/app_unit.dart';
import 'package:fiber_app_lints/src/code/code_change.dart';
import 'package:fiber_app_lints/src/code/unused_code_kind.dart';
import 'package:fiber_app_lints/src/code/unused_declaration.dart';
import 'package:fiber_app_lints/src/code/unused_finder.dart';

/// The public widgets of the files of `widgets/` no other file builds.
final class UnusedWidgets extends UnusedFinder {
  /// The finder of the files of [app].
  const UnusedWidgets(super.app);

  @override
  List<UnusedDeclaration> findIn(AppUnit unit) {
    if (!ViewFile.isWidget(unit.path) || app.exported.contains(unit.library)) return const <UnusedDeclaration>[];
    final library = unit.result.libraryElement;
    final widgets = <ClassDeclaration>[
      for (final declaration in unit.result.unit.declarations.whereType<ClassDeclaration>())
        if (_isPublicWidget(declaration) &&
            !app.isUsedOutside(unit: unit, element: declaration.declaredFragment?.element))
          declaration,
    ];
    if (widgets.isEmpty) return const <UnusedDeclaration>[];
    final public = _publicDeclarationsOf(library);
    final isWholeFile =
        library.fragments.length == 1 &&
        public.length == widgets.length &&
        widgets.every((widget) => public.contains(widget.declaredFragment?.element));
    final changes = isWholeFile
        ? <CodeChange>[CodeChange.deletion(unit.result.path), ...app.importsOf(unit)]
        : const <CodeChange>[];
    return widgets
        .map(
          (widget) => UnusedDeclaration(
            kind: UnusedCodeKind.widget,
            path: unit.path,
            line: unit.lineOf(widget.namePart.typeName.offset),
            name: widget.namePart.typeName.lexeme,
            detail: isWholeFile ? '' : 'its file declares more, remove it by hand',
            changes: changes,
          ),
        )
        .toList();
  }

  /// Whether [declaration] is a public widget, its `State` left out.
  static bool _isPublicWidget(ClassDeclaration declaration) {
    final element = declaration.declaredFragment?.element;
    return element != null &&
        !element.isPrivate &&
        element.allSupertypes.any((type) => FlutterElement.isFlutterClass(element: type.element, name: 'Widget'));
  }

  /// The public declarations of [library].
  static List<Element> _publicDeclarationsOf(LibraryElement library) => <Element>[
    for (final element in <Element>[
      ...library.classes,
      ...library.enums,
      ...library.mixins,
      ...library.extensions,
      ...library.extensionTypes,
      ...library.typeAliases,
      ...library.topLevelFunctions,
      ...library.topLevelVariables,
    ])
      if (element.name != null && !element.isPrivate) element,
  ];
}
