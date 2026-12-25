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
import 'package:fiber_app_lints/src/analysis/provider/log_groups.dart';
import 'package:fiber_app_lints/src/fixes/text/moved_declaration.dart';
import 'package:fiber_lint/fiber_lint.dart';

/// The quick fix of `log_messages_at_top`: moves the group of log messages
/// of a provider, declared below its state or the provider, right above
/// the first of them, with its comments and annotations. A blank line
/// separates it from the state.
///
/// ```dart
/// @Log(tag: 'settings')
/// abstract final class SettingsLogs { ... } // was below SettingsState
///
/// final class SettingsState { ... }
/// ```
///
/// A second group is left where it is: its messages go into the first
/// one, which only the developer can merge.
final class MoveLogMessagesToTop extends SingleLocationFix with FileEdits {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.moveLogMessagesToTop',
    DartFixKindPriority.standard,
    'Move the log messages above the state',
  );

  /// The fix for the diagnostic of [context].
  MoveLogMessagesToTop({required super.context}) : super(fixKind: kind);

  @override
  List<TextEdit> get edits {
    final unit = unitResult.unit;
    final group = LogGroups.misplacedIn(unit);
    final anchor = LogGroups.anchorOf(unit);
    if (group == null || anchor == null || node.thisOrAncestorOfType<ClassDeclaration>() != group) {
      return const <TextEdit>[];
    }
    final declarations = unit.declarations;
    final moved = MovedDeclaration(
      content: unitResult.content,
      declaration: group,
      previous: declarations[declarations.indexOf(group) - 1],
    );
    final eol = defaultEol;
    return <TextEdit>[Insertion(offset: anchor.offset, text: '${moved.text}$eol$eol'), Deletion(moved.range)];
  }
}
