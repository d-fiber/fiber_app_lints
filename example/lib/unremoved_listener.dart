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

import 'package:app_lints_example/counter_state.dart';
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/foundation.dart';

/// `unremoved_listener` (opt-in): a listener added to another notifier and
/// never removed keeps this view model alive after its dispose. Remove it
/// in `dispose`.
final class UnremovedListenerDemo extends ProviderNotifier<CounterState> {
  /// The name to follow.
  final ValueListenable<String> name;

  /// The count to follow.
  final ValueListenable<int> count;

  /// A view model that follows [name] and [count].
  UnremovedListenerDemo({required this.name, required this.count})
    : super(CounterState()) {
    // expect: unremoved_listener
    name.addListener(_onChange);
    count.addListener(_onChange);
  }

  void _onChange() {
    state
      ..name = name.value
      ..count = count.value;
    notifyListeners();
  }

  @override
  void dispose() {
    count.removeListener(_onChange);
    super.dispose();
  }
}
