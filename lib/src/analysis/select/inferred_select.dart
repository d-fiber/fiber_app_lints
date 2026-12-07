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

import 'package:fiber_app_lints/src/analysis/ast/closures.dart';
import 'package:fiber_app_lints/src/analysis/consumers/scope_consumer.dart';
import 'package:fiber_app_lints/src/analysis/reads/read_path.dart';
import 'package:fiber_app_lints/src/analysis/reads/read_scan.dart';
import 'package:fiber_app_lints/src/analysis/select/select_expression.dart';
import 'package:fiber_app_lints/src/analysis/types/provider_declarations.dart';

/// A `select` computed from what a builder reads.
///
/// [parameterName] is the name of the builder parameter (`p`), reused as the
/// `select` parameter; [expression] is the body (`p.state.title` or
/// `[p.a, p.b]`); [paths] are the reads it selects.
final class InferredSelect {
  /// The name of the builder parameter (`p`), reused as the `select`
  /// parameter.
  final String parameterName;

  /// The body of the `select` (`p.state.title` or `[p.a, p.b]`).
  final String expression;

  /// The reads the `select` selects.
  final List<ReadPath> paths;

  /// Creates the `select` `(parameterName) => expression` that selects
  /// [paths].
  const InferredSelect({
    required this.parameterName,
    required this.expression,
    required this.paths,
  });
}

/// The `select` that [consumer] should have, computed from what its builder
/// (or painter) reads, or null when it cannot be computed safely.
///
/// It cannot when the callback is not a closure, has no parameter, lets the
/// notifier escape (`compute(p)`), or reads only stable values.
InferredSelect? inferSelect(ScopeConsumer consumer) {
  final builder = consumer.callback;
  if (builder == null) return null;
  final parameter = closureParameter(closure: builder, index: 0);
  if (parameter == null) return null;
  final scan = scanReads(
    body: builder.body,
    isNotifier: refersToConsumerNotifier(
      parameter: parameter,
      type: scopeTypeArgument(consumer.node),
    ),
  );
  if (scan.hasEscaped) return null;
  final paths = minimalPaths(scan.paths.where((path) => !path.isStableValue));
  if (paths.isEmpty) return null;
  final name = parameter.name ?? 'p';
  return InferredSelect(
    parameterName: name,
    expression: selectExpression(parameterName: name, paths: paths),
    paths: paths,
  );
}
