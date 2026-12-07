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

/// `unstored_subscription`: a subscription never cancelled keeps the view
/// model listening after its screen is closed. The quick fix adds
/// `.store(this)`, which cancels it on dispose.
final class UnstoredSubscriptionDemo extends ProviderNotifier<CounterState> {
  final Stream<void> _ticks = Stream<void>.periodic(const Duration(seconds: 1));

  /// A view model fed by two tickers.
  UnstoredSubscriptionDemo() : super(CounterState()) {
    // expect: unstored_subscription
    _ticks.listen((_) => _onTick());
    _ticks.listen((_) => _onTick()).store(this);
  }

  void _onTick() {
    state.count++;
    notifyListeners();
  }
}
