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
import 'package:analyzer_plugin/utilities/range_factory.dart';
import 'package:fiber_app_lints/src/analysis/consumers/scope_consumer.dart';
import 'package:fiber_app_lints/src/analysis/select/select_mismatch.dart';

/// The quick fix of `select_builder_mismatch`: rewrites `select` so it
/// returns everything the builder reads.
///
/// ```dart
/// select: (p) => p.state.isSending,              // before
/// select: (p) => [p.state.isSending, p.filter],  // after
/// ```
final class CompleteSelect extends ResolvedCorrectionProducer {
  /// The fix kind: `{0}` is the new select.
  static const kind = FixKind(
    'provider.fix.completeSelect',
    DartFixKindPriority.standard,
    "Change select to '{0}'",
  );

  /// The inserted code, shown in the label of the fix once computed.
  String _label = '';

  /// The fix for the diagnostic of [context].
  CompleteSelect({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => kind;

  @override
  List<String> get fixArguments => [_label];

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final consumer = ScopeConsumer.enclosing(node);
    if (consumer == null) return;
    final select = consumer.select;
    final mismatch = selectMismatch(consumer);
    if (select is! FunctionExpression || mismatch == null) return;

    final code = '(${mismatch.parameterName}) => ${mismatch.expression}';
    _label = code;
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(range.node(select), code);
    });
  }
}
