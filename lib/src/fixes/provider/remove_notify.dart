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
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_members.dart';
import 'package:fiber_app_lints/src/fixes/removed_lines.dart';

/// The quick fix of `duplicate_notify` and `notify_in_dispose`: removes
/// the `notifyListeners();` statement, with its line.
///
/// ```dart
/// state.lines = lines;
/// notifyListeners();
/// notifyListeners(); // removed
/// ```
///
/// It is not offered for a notify that is not a statement of its own,
/// such as the body of `=> notifyListeners()`, nor for a call to a member
/// that notifies.
final class RemoveNotify extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind('fiber.fix.removeNotify', DartFixKindPriority.standard, 'Remove the notifyListeners()');

  /// The fix for the diagnostic of [context].
  RemoveNotify({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.automatically;

  @override
  FixKind get fixKind => kind;

  @override
  FixKind get multiFixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final notify = node.thisOrAncestorOfType<MethodInvocation>();
    final statement = notify?.parent;
    if (notify == null ||
        !ProviderMembers.isNotify(notify) ||
        statement is! ExpressionStatement ||
        statement.parent is! Block) {
      return;
    }
    final range = removedLines(content: unitResult.content, start: statement.offset, end: statement.end);
    await builder.addDartFileEdit(file, (builder) {
      builder.addDeletion(range);
    });
  }
}
