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

/// The quick fix of `navigation_in_init_state`: moves the statement of
/// `initState` that opens a dialog or a screen to the end of `ready`.
///
/// `ready` is created after `initState` when the provider has none, and an
/// `initState` left empty is removed:
///
/// ```dart
/// // Before
/// @override
/// void initState(BuildContext context) {
///   unawaited(showDialog(context: context, builder: Onboarding.new));
/// }
///
/// // After
/// @override
/// void ready(BuildContext context) {
///   unawaited(showDialog(context: context, builder: Onboarding.new));
/// }
/// ```
///
/// Nothing is offered when `ready` is written with `=>`, names its context
/// differently, or when the statement reads a variable of `initState`.
final class MoveToReady extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.moveToReady',
    DartFixKindPriority.standard,
    'Move it to ready',
  );

  /// The fix for the diagnostic of [context].
  MoveToReady({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final method = node.thisOrAncestorOfType<MethodDeclaration>();
    final owner = method?.parent?.parent;
    final parameters = method?.parameters?.parameters;
    if (method == null ||
        method.name.lexeme != 'initState' ||
        owner is! ClassDeclaration ||
        parameters == null ||
        parameters.length != 1) {
      return;
    }
    final parameter = parameters.first;
    final move = HookMove(
      content: unitResult.content,
      owner: owner,
      hook: 'ready',
      contextName: parameter.name?.lexeme ?? 'context',
      contextElement: parameter.declaredFragment?.element,
    );
    final body = method.body;
    final statement = HookMove.statementOf(node: node, body: body);
    final moved = body is ExpressionFunctionBody ? body.expression : statement;
    if (moved == null) return;
    final edits = move.edits(
      member: method,
      moved: moved,
      removesMember:
          body is ExpressionFunctionBody ||
          (body is BlockFunctionBody && body.block.statements.length == 1),
      removal: move.removeLines(moved),
      after: method,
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
