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

/// What is known on the paths that reach a point of a body.
final class FlowState {
  /// No path reaches the point.
  static const FlowState unreachable = FlowState(
    isReachable: false,
    isPossiblyNotified: false,
    isPossiblyFresh: false,
    pending: <Object>[],
  );

  /// Anything may have happened before the point.
  static const FlowState unknown = FlowState(
    isReachable: true,
    isPossiblyNotified: true,
    isPossiblyFresh: true,
    pending: <Object>[],
  );

  /// Whether a path reaches the point.
  final bool isReachable;

  /// Whether, on a path, the last thing done was a notify.
  final bool isPossiblyNotified;

  /// Whether, on a path, something changed or was awaited since the last
  /// notify, or nothing was notified yet.
  final bool isPossiblyFresh;

  /// The notifies run on a path with no notify after them yet.
  final List<Object> pending;

  /// The notifies run in a loop, on a path that has not left it yet.
  final List<AstNode> looping;

  /// The start of a body.
  static const FlowState start = FlowState(
    isReachable: true,
    isPossiblyNotified: false,
    isPossiblyFresh: true,
    pending: <Object>[],
  );

  const FlowState({
    required this.isReachable,
    required this.isPossiblyNotified,
    required this.isPossiblyFresh,
    required this.pending,
    this.looping = const <AstNode>[],
  });

  FlowState copyWith({
    bool? isPossiblyNotified,
    bool? isPossiblyFresh,
    List<Object>? pending,
    List<AstNode>? looping,
  }) => FlowState(
    isReachable: isReachable,
    isPossiblyNotified: isPossiblyNotified ?? this.isPossiblyNotified,
    isPossiblyFresh: isPossiblyFresh ?? this.isPossiblyFresh,
    pending: pending ?? this.pending,
    looping: looping ?? this.looping,
  );

  /// The paths of this state and of [other].
  FlowState merge(FlowState other) {
    if (!other.isReachable) return this;
    if (!isReachable) return other;
    return FlowState(
      isReachable: true,
      isPossiblyNotified: isPossiblyNotified || other.isPossiblyNotified,
      isPossiblyFresh: isPossiblyFresh || other.isPossiblyFresh,
      pending: _union(first: pending, second: other.pending),
      looping: _union(first: looping, second: other.looping),
    );
  }

  static List<T> _union<T>({required List<T> first, required List<T> second}) {
    if (second.isEmpty) return first;
    if (first.isEmpty) return second;
    return <T>[...first, ...second.where((item) => !first.contains(item))];
  }
}
