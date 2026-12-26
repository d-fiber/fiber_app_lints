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
import 'package:fiber_app_lints/src/analysis/ast/closures.dart';
import 'package:fiber_app_lints/src/analysis/consumers/scope_consumer.dart';
import 'package:fiber_app_lints/src/analysis/reads/read_path.dart';
import 'package:fiber_app_lints/src/analysis/reads/read_scan.dart';
import 'package:fiber_app_lints/src/analysis/select/call_read.dart';
import 'package:fiber_app_lints/src/analysis/select/select_expression.dart';
import 'package:fiber_app_lints/src/analysis/types/provider_declarations.dart';

/// What the builder of a consumer reads that its `select` misses.
///
/// [missing] holds every read of a missed value, a getter chain or a method
/// call, in source order (one diagnostic each); [parameterName] and
/// [expression] give the complete `select` that would cover them:
/// `(p) => [p.a, p.b, p.format()]`.
final class SelectMismatch {
  /// Every read of a missed value, in source order.
  final List<Expression> missing;

  /// The name of the `select` parameter (`p`).
  final String parameterName;

  /// The body of the complete `select` (`[p.a, p.b]`).
  final String expression;

  /// Creates the mismatch of the [missing] reads, covered by the `select`
  /// `(parameterName) => expression`.
  const SelectMismatch({required this.missing, required this.parameterName, required this.expression});
}

/// The builder (or painter) reads that the `select` of [consumer] does not
/// cover, or null when there is nothing to report or when the `select`
/// cannot be analyzed (not a closure, or the notifier escapes into a
/// function: `select: (p) => compute(p)`).
SelectMismatch? selectMismatch(ScopeConsumer consumer) {
  final select = consumer.select;
  final builder = consumer.callback;
  if (select is! FunctionExpression || builder == null) return null;
  final selectParameter = closureParameter(closure: select, index: 0);
  final builderParameter = closureParameter(closure: builder, index: 0);
  if (selectParameter == null || builderParameter == null) return null;
  final type = scopeTypeArgument(consumer.node);

  final selected = scanReads(
    body: select.body,
    isNotifier: refersToConsumerNotifier(parameter: selectParameter, type: type),
  );
  if (selected.isEscapedOutsideCalls) return null;
  final selectedPaths = [
    for (final path in selected.paths)
      if (!isCallReceiver(path)) path,
  ];

  final read = scanReads(
    body: builder.body,
    isNotifier: refersToConsumerNotifier(parameter: builderParameter, type: type),
  );
  final missedKeys = <String>{};
  final missed = <ReadPath>[];
  for (final path in read.paths) {
    if (path.isStableValue || isCallReceiver(path)) continue;
    if (selectedPaths.any((selectedPath) => selectedPath.covers(path))) continue;
    if (missedKeys.add(path.key)) missed.add(path);
  }

  final selectedCalls = callReads(scan: selected, closure: select);
  final selectedCallKeys = selectedCalls.map((call) => call.key).toSet();
  final missedCalls = <CallRead>[];
  final entries = <String>[];
  final name = selectParameter.name ?? 'p';
  for (final call in callReads(scan: read, closure: builder)) {
    final receiver = call.receiver;
    if (selectedCallKeys.contains(call.key) ||
        (receiver != null && selectedPaths.any((selectedPath) => selectedPath.covers(receiver))) ||
        selectedPaths.any(call.isEntryOf)) {
      continue;
    }
    if (call.isWritable) {
      missedCalls.add(call);
      continue;
    }
    final entry = call.entriesRootedAt(name);
    if (entry == null) continue;
    missedCalls.add(call);
    if (!entries.contains(entry)) entries.add(entry);
  }
  if (missed.isEmpty && missedCalls.isEmpty) return null;

  final calls = <String>[];
  for (final call in [...selectedCalls, ...missedCalls]) {
    if (!call.isWritable) continue;
    final written = call.rootedAt(name);
    if (!calls.contains(written)) calls.add(written);
  }
  final missing = <Expression>[
    for (final path in read.paths)
      if (missedKeys.contains(path.key)) path.node,
    for (final call in missedCalls) call.node,
  ]..sort((a, b) => a.offset.compareTo(b.offset));
  return SelectMismatch(
    missing: missing,
    parameterName: name,
    expression: selectExpression(
      parameterName: name,
      paths: minimalPaths([...selectedPaths, ...missed]),
      calls: [...calls, ...entries],
    ),
  );
}
