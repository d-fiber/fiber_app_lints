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

import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/fixes/text/moved_declaration.dart';
import 'package:fiber_app_lints/src/rules/feature/constants_at_top.dart';
import 'package:fiber_lint/rule_kit.dart';

/// The quick fix of `constants_at_top`: moves every constant of the file
/// that is too low right after the constants already at the top, or after
/// the imports, in the order they were written, with their comments and
/// annotations. A blank line separates each of them.
///
/// ```dart
/// import 'package:fiber_app/mobile.dart';
///
/// const double _gap = 8; // was below SettingsView
///
/// final class SettingsView extends StatelessWidget { ... }
/// ```
final class MoveConstantsToTop extends SingleLocationFix with FileEdits {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.moveConstantsToTop',
    DartFixKindPriority.standard,
    'Move the constants to the top of the file',
  );

  /// The fix for the diagnostic of [context].
  MoveConstantsToTop({required super.context}) : super(fixKind: kind);

  @override
  List<TextEdit> get edits {
    final unit = unitResult.unit;
    final content = unitResult.content;
    final misplaced = ConstantsAtTop.misplacedIn(unit);
    if (misplaced.isEmpty) return const <TextEdit>[];
    final declarations = unit.declarations;
    final inPlace = declarations.takeWhile((declaration) => declaration is TopLevelVariableDeclaration).lastOrNull;
    final anchor = inPlace?.end ?? unit.directives.lastOrNull?.end;
    final eol = defaultEol;
    final moved = misplaced
        .map(
          (declaration) => MovedDeclaration(
            content: content,
            declaration: declaration,
            previous: declarations[declarations.indexOf(declaration) - 1],
          ),
        )
        .toList();
    final text = moved.map((declaration) => declaration.text).join('$eol$eol');
    return <TextEdit>[
      for (final declaration in moved) Deletion(declaration.range),
      if (anchor == null)
        Insertion(offset: declarations.first.offset, text: '$text$eol$eol')
      else
        Insertion(offset: anchor, text: '$eol$eol$text'),
    ];
  }
}
