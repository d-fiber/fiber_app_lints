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
import 'package:analyzer_plugin/utilities/range_factory.dart';
import 'package:fiber_lint/rule_kit.dart';

/// The quick fix of `select_mutable_object` on a record: `(a, b)` becomes
/// `[a, b]`, which `select` compares by content.
final class UseListInSelect extends AcrossFilesFix with FileEdits {
  /// The fix kind.
  static const kind = FixKind(
    'provider.fix.useListInSelect',
    DartFixKindPriority.standard,
    'Return a list instead of a record',
  );

  /// The fix for the diagnostic of [context].
  UseListInSelect({required super.context}) : super(fixKind: kind);

  @override
  List<TextEdit> get edits {
    final record = node.thisOrAncestorOfType<RecordLiteral>();
    if (record == null) return const <TextEdit>[];
    final content = unitResult.content;
    final fields = record.fields
        .map((field) => content.substring(field.fieldExpression.offset, field.fieldExpression.end))
        .toList();
    return <TextEdit>[Replacement(range: range.node(record), text: '[${fields.join(', ')}]')];
  }
}
