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
import 'package:fiber_app_lints/src/analysis/code/generated_file.dart';
import 'package:fiber_app_lints/src/code/app_unit.dart';
import 'package:fiber_app_lints/src/code/code_change.dart';
import 'package:fiber_app_lints/src/code/use_key.dart';
import 'package:fiber_app_lints/src/fixes/text/removed_lines.dart';

/// The files of an app, and what each kind of declaration needs to know
/// about the others.
final class AppFiles {
  /// Every file read.
  final List<AppUnit> units;

  /// The files of `lib/` that are not generated.
  final List<AppUnit> lib;

  /// The libraries another library of `lib/` exports.
  final List<String> exported;

  /// The files [units] of the app at [root].
  AppFiles({required this.units, required String root})
    : lib = <AppUnit>[
        for (final unit in units)
          if (!unit.isTest && !isGeneratedPath(unit.path)) unit,
      ],
      exported = _exportedBy(units: units, root: root);

  /// Whether a file of another library than [unit] names [element].
  bool isUsedOutside({required AppUnit unit, required Element? element}) {
    final key = useKeyOf(element);
    return key == null || units.any((other) => other.library != unit.library && other.names.contains(key));
  }

  /// The removal of the import of [unit] from every other file read.
  List<CodeChange> importsOf(AppUnit unit) => <CodeChange>[
    for (final other in units)
      if (other.library != unit.library)
        for (final directive in other.result.unit.directives.whereType<ImportDirective>())
          if (directive.libraryImport?.importedLibrary?.firstFragment.source.fullName == unit.result.path)
            other.deletion(removedLines(content: other.result.content, start: directive.offset, end: directive.end)),
  ];

  /// The libraries of `lib/` that another library of `lib/` exports, from
  /// the root of the app.
  static List<String> _exportedBy({required List<AppUnit> units, required String root}) {
    final exported = <String>[];
    for (final unit in units) {
      if (unit.isTest) continue;
      for (final directive in unit.result.unit.directives.whereType<ExportDirective>()) {
        final target = directive.libraryExport?.exportedLibrary?.firstFragment.source.fullName;
        if (target == null) continue;
        final library = AppUnit.inPackage(path: target, root: root);
        if (library != unit.library && !exported.contains(library)) exported.add(library);
      }
    }
    return exported;
  }
}
