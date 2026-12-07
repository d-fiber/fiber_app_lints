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
import 'package:analyzer_plugin/utilities/assist/assist.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/consumers/scope_consumer.dart';
import 'package:fiber_app_lints/src/analysis/select/inferred_select.dart';
import 'package:fiber_app_lints/src/fixes/leading_indent.dart';

/// The quick fix of `prefer_provider_select`: writes the `select` from what
/// the builder reads, `(p) => p.state.x` or a list for several values.
///
/// It is also an assist on any consumer without `select`, even where the
/// rule stays silent, so you can add one whenever you choose.
final class AddSelect extends ResolvedCorrectionProducer {
  /// The fix kind: `{0}` is the inserted select.
  static const kind = FixKind(
    'provider.fix.addSelect',
    DartFixKindPriority.standard,
    "Add 'select: {0}'",
  );

  /// The assist kind: `{0}` is the inserted select.
  static const assist = AssistKind(
    'provider.assist.addSelect',
    30,
    "Add 'select: {0}'",
  );

  /// The inserted code, shown in the label of the fix once computed.
  String _label = '';

  /// The fix (or assist) for the diagnostic or cursor of [context].
  AddSelect({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => kind;

  @override
  List<String> get fixArguments => [_label];

  @override
  AssistKind get assistKind => assist;

  @override
  List<String> get assistArguments => [_label];

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final consumer = ScopeConsumer.enclosing(node);
    if (consumer == null || consumer.select != null) return;
    final callbackArgument = consumer.callbackArgument;
    final select = inferSelect(consumer);
    if (callbackArgument == null || select == null) return;

    final code = '(${select.parameterName}) => ${select.expression}';
    _label = code;
    final indent = leadingIndent(
      content: unitResult.content,
      offset: callbackArgument.offset,
    );
    final text = indent == null ? 'select: $code, ' : 'select: $code,\n$indent';
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleInsertion(callbackArgument.offset, text);
    });
  }
}
