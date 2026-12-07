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

import 'package:fiber_app_lints/src/analysis/reads/read_path.dart';

/// [paths] without duplicates and without the paths a shorter one covers,
/// in source order.
///
/// ```dart
/// minimalPaths([p.state.title, p.state, p.count]); // [p.state, p.count]
/// ```
List<ReadPath> minimalPaths(Iterable<ReadPath> paths) {
  final kept = <ReadPath>[];
  final shortestFirst = [...paths]
    ..sort((a, b) => a.segments.length.compareTo(b.segments.length));
  for (final path in shortestFirst) {
    if (kept.any((keptPath) => keptPath.covers(path))) continue;
    kept.add(path);
  }
  return kept..sort((a, b) => a.node.offset.compareTo(b.node.offset));
}

/// The body of a `select` that returns [paths], rooted at [parameterName]:
/// `p.a` for one path, `[p.a, p.b]` for several.
///
/// Several values are returned as a list, never as a record:
/// `ProviderBuilder` compares lists by content, while a record is always
/// considered changed and would rebuild on every notify.
///
/// [calls] are written after the paths, already rooted at [parameterName]:
/// `[p.a, p.format()]`.
String selectExpression({
  required String parameterName,
  required List<ReadPath> paths,
  List<String> calls = const <String>[],
}) {
  final values = [
    for (final path in paths) path.rootedAt(parameterName),
    ...calls,
  ];
  return values.length == 1 ? values.single : '[${values.join(', ')}]';
}
