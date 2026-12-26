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

import 'package:fiber_app_lints/src/analysis/notify/flow_state.dart';

/// What the code of a member of the file does where it is called, before
/// its first `await`.
final class MemberSummary {
  /// What a member the reading is still inside, or calls through a cycle,
  /// may do.
  static const MemberSummary unknown = MemberSummary(
    isFollowing: false,
    afterNotified: FlowState.unknown,
    afterFresh: FlowState.unknown,
    isChanging: true,
    isPossiblyNotifying: false,
  );

  /// A member without a body, which does nothing the reading sees.
  static const MemberSummary none = MemberSummary(
    isFollowing: false,
    afterNotified: FlowState(isReachable: true, isPossiblyNotified: true, isPossiblyFresh: false, pending: <Object>[]),
    afterFresh: FlowState(isReachable: true, isPossiblyNotified: false, isPossiblyFresh: true, pending: <Object>[]),
    isChanging: false,
    isPossiblyNotifying: false,
  );

  /// Whether it notifies on every path.
  final bool isFollowing;

  /// The state at its end when it is called right after a notify.
  final FlowState afterNotified;

  /// The state at its end when it is called after a change.
  final FlowState afterFresh;

  /// Whether it may change something.
  final bool isChanging;

  /// Whether it notifies on at least one path.
  final bool isPossiblyNotifying;

  const MemberSummary({
    required this.isFollowing,
    required this.afterNotified,
    required this.afterFresh,
    required this.isChanging,
    required this.isPossiblyNotifying,
  });
}
