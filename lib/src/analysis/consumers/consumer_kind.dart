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

import 'package:fiber_app_lints/src/analysis/types/provider_class.dart';

/// The widgets of `provider` that run a closure with the notifier each
/// time it notifies, or each time their `select` changes.
enum ConsumerKind {
  /// `ProviderBuilder(builder: (p) ...)` and
  /// `ProviderBuilder.child(builder: (p, child) ...)`.
  providerBuilder(
    widget: ProviderClass.providerBuilder,
    callbackName: 'builder',
    update: 'rebuild',
  ),

  /// `ProviderPaint(painter: (p, canvas, size) ...)`.
  providerPaint(
    widget: ProviderClass.providerPaint,
    callbackName: 'painter',
    update: 'repaint',
  );

  /// The class of the widget; diagnostics show its name.
  final ProviderClass widget;

  /// The name of the argument that receives the closure reading the
  /// notifier.
  final String callbackName;

  /// What the widget does when the notifier changes: `rebuild` or
  /// `repaint`.
  final String update;

  /// A widget named [widget] whose [callbackName] closure reads the
  /// notifier.
  const ConsumerKind({
    required this.widget,
    required this.callbackName,
    required this.update,
  });

  /// [update] in the third person: `rebuilds` or `repaints`.
  String get updates => '${update}s';

  /// The kind of consumer that [widget] is, or null when [widget] is not a
  /// consumer (a `Provider`, a `ProviderOpacity`) or not a class of
  /// `provider` at all.
  ///
  /// ```dart
  /// ConsumerKind.of(ProviderClass.providerPaint); // ConsumerKind.providerPaint
  /// ConsumerKind.of(ProviderClass.provider); // null
  /// ```
  static ConsumerKind? of(ProviderClass? widget) {
    for (final kind in values) {
      if (kind.widget == widget) return kind;
    }
    return null;
  }
}
