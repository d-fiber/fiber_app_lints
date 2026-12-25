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
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:fiber_app_lints/src/analysis/code/top_constants.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';
import 'package:fiber_app_lints/src/code/app_unit.dart';
import 'package:fiber_app_lints/src/code/code_change.dart';
import 'package:fiber_app_lints/src/code/unused_code_kind.dart';
import 'package:fiber_app_lints/src/code/unused_declaration.dart';
import 'package:fiber_app_lints/src/code/unused_finder.dart';
import 'package:fiber_app_lints/src/code/use_key.dart';
import 'package:fiber_app_lints/src/fixes/text/removed_lines.dart';

/// The public top-level constants of a view, a widget or a provider that
/// no other file reads.
final class UnusedConstants extends UnusedFinder {
  /// The finder of the files of [app].
  const UnusedConstants(super.app);

  @override
  List<UnusedDeclaration> findIn(AppUnit unit) {
    final library = unit.library;
    if (!ViewFile.isView(library) && !ViewFile.isWidget(library) && !library.endsWith(ProviderFile.suffix) ||
        app.exported.contains(library)) {
      return const <UnusedDeclaration>[];
    }
    final own = <AppUnit>[
      for (final other in app.units)
        if (other.library == library) other,
    ];
    final unused = <UnusedDeclaration>[];
    for (final variable in TopConstants.publicOf(unit.result.unit)) {
      final element = TopConstants.elementOf(variable);
      if (app.isUsedOutside(unit: unit, element: element)) continue;
      final key = useKeyOf(element);
      final name = variable.name.lexeme;
      final line = unit.lineOf(variable.name.offset);
      if (own.any((other) => other.names.contains(key))) {
        if (ViewFile.isWidget(library)) continue;
        final private = '_$name';
        final isTaken = own.any((other) => _writes(unit: other.result.unit, name: private));
        unused.add(
          UnusedDeclaration(
            kind: UnusedCodeKind.localConstant,
            path: unit.path,
            line: line,
            name: name,
            detail: isTaken ? "'$private' is taken, rename it by hand" : '',
            changes: isTaken
                ? const <CodeChange>[]
                : _renames(variable: variable, unit: unit, own: own, name: private, key: key),
          ),
        );
        continue;
      }
      unused.add(
        UnusedDeclaration(
          kind: UnusedCodeKind.constant,
          path: unit.path,
          line: line,
          name: name,
          changes: <CodeChange>[_removal(variable: variable, unit: unit)],
        ),
      );
    }
    return unused;
  }

  /// The removal of [variable], with its comments and the blank line it
  /// leaves, or only its name, its value and a comma when it shares its
  /// declaration, as in `const int a = 1, b = 2;`.
  static CodeChange _removal({required VariableDeclaration variable, required AppUnit unit}) {
    final list = variable.parent;
    final declaration = list?.parent;
    if (list is! VariableDeclarationList || declaration == null) {
      return unit.deletion(SourceRange(variable.offset, variable.length));
    }
    final variables = list.variables;
    final index = variables.indexOf(variable);
    final SourceRange range;
    if (variables.length > 1) {
      range = index < variables.length - 1
          ? SourceRange(variable.offset, variables[index + 1].offset - variable.offset)
          : SourceRange(variables[index - 1].end, variable.end - variables[index - 1].end);
    } else {
      range = removedLines(content: unit.result.content, start: declaration.offset, end: declaration.end);
    }
    return unit.deletion(range);
  }

  /// The renaming of [variable] to [name], with every use of it in [own],
  /// the files of its library.
  static List<CodeChange> _renames({
    required VariableDeclaration variable,
    required AppUnit unit,
    required List<AppUnit> own,
    required String name,
    required String? key,
  }) {
    final length = variable.name.length;
    return <CodeChange>[
      CodeChange(path: unit.result.path, offset: variable.name.offset, length: length, replacement: name),
      for (final other in own)
        for (final offset in (UseOffsets(key)..read(other.result.unit)).offsets)
          CodeChange(path: other.result.path, offset: offset, length: length, replacement: name),
    ];
  }

  /// Whether [unit] writes the identifier [name] anywhere.
  static bool _writes({required CompilationUnit unit, required String name}) {
    for (Token token = unit.beginToken; !token.isEof; token = token.next ?? unit.endToken) {
      if (token.isIdentifier && token.lexeme == name) return true;
    }
    return false;
  }
}
