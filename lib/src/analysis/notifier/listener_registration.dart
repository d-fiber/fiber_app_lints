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
import 'package:fiber_app_lints/src/analysis/ast/this_prefix.dart';
import 'package:fiber_parity/parity.dart';

/// A listener added to, or removed from, a listenable, as written in the
/// source: `other.addListener(_onZone)` gives the target `other` and the
/// callback `_onZone`.
///
/// `unremoved_listener` matches an `addListener` with a `removeListener` by
/// their text, so both sides are reduced to this value: `this.other` and
/// `other` give the same registration, and two registrations are equal when
/// their target and callback are.
final class ListenerRegistration with Parity {
  /// The source of the listenable, without a leading `this.`.
  final String target;

  /// The source of the callback, without a leading `this.`.
  final String callback;

  /// The registration of [callback] on [target], both without a leading
  /// `this.`.
  const ListenerRegistration({required this.target, required this.callback});

  /// The registration of the [callback] argument of an `addListener` or a
  /// `removeListener` called on [target].
  ListenerRegistration.of({
    required Expression target,
    required AstNode callback,
  }) : this(
         target: withoutThisPrefix(target.toSource()),
         callback: withoutThisPrefix(callback.toSource()),
       );

  @override
  void props(ParityProps props) => props
    ..value('target', target)
    ..value('callback', callback);
}
