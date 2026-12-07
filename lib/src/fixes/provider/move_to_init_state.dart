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
import 'package:fiber_app_lints/src/fixes/provider/move_to_hook.dart';

/// The quick fix of `load_in_constructor`: moves the statement of the
/// constructor that starts a load to the end of `initState`.
///
/// `initState` is created after the constructors when the provider has
/// none, and a constructor body left empty is written `;`:
///
/// ```dart
/// // Before
/// TasksProvider() : super(TasksState()) {
///   unawaited(_load());
/// }
///
/// // After
/// TasksProvider() : super(TasksState());
///
/// @override
/// void initState(BuildContext context) {
///   unawaited(_load());
/// }
/// ```
///
/// Only a statement of the body of the constructor is moved: a load in an
/// initializer or in the value of a field is moved by hand. Nothing is
/// offered when `initState` is written with `=>`, or when the statement
/// reads a parameter or a variable of the constructor.
final class MoveToInitState extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.moveToInitState',
    DartFixKindPriority.standard,
    'Move it to initState',
  );

  /// The fix for the diagnostic of [context].
  MoveToInitState({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final constructor = node.thisOrAncestorOfType<ConstructorDeclaration>();
    final owner = constructor?.parent?.parent;
    if (constructor == null || owner is! ClassDeclaration) return;
    final body = constructor.body;
    final statement = HookMove.statementOf(node: node, body: body);
    if (statement == null || body is! BlockFunctionBody) return;
    final move = HookMove(
      content: unitResult.content,
      owner: owner,
      hook: 'initState',
      contextName: 'context',
    );
    final before = body.beginToken.previous;
    final edits = move.edits(
      member: constructor,
      moved: statement,
      removesMember: false,
      removal: body.block.statements.length == 1 && before != null
          ? HookEdit(
              offset: before.end,
              length: body.end - before.end,
              text: ';',
            )
          : move.removeLines(statement),
      after: owner.body.members.lastWhere(
        (member) => member is ConstructorDeclaration,
      ),
    );
    if (edits == null) return;
    await builder.addDartFileEdit(file, (builder) {
      for (final edit in edits) {
        builder.addSimpleReplacement(
          SourceRange(edit.offset, edit.length),
          edit.text,
        );
      }
    });
  }
}
