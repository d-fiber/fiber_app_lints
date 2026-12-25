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
import 'package:fiber_app_lints/src/analysis/notify/flow_state.dart';

/// A statement that `break`, `continue` or a `return` of a closure jumps
/// out of: a loop, a `switch`, a labeled statement, or a closure that runs
/// on the spot.
final class JumpTarget {
  /// The statement or the closure.
  final AstNode node;

  /// The labels of [node].
  final List<String> labels;

  /// Whether `continue` goes back to its start.
  final bool isLoop;

  /// Whether its `return` ends one turn of it.
  final bool isClosure;

  /// Whether its body awaits, so that a notify in it is shown each turn.
  final bool isAwaiting;

  /// The paths that leave it with `break`.
  FlowState breaks = FlowState.unreachable;

  /// The paths that go back to its start, with `continue`, the end of its
  /// body, or the `return` of a closure.
  FlowState continues = FlowState.unreachable;

  JumpTarget({
    required this.node,
    required this.labels,
    required this.isLoop,
    required this.isClosure,
    required this.isAwaiting,
  });
}
