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

/// The classes of provider that the rules recognize, matched by name and
/// library URI.
///
/// The plugin cannot depend on Flutter, so it cannot depend on `provider`
/// either: a value of this enum stands for a class of `provider` without
/// importing it, and keeps every rule from misspelling its name.
///
/// ```dart
/// ProviderClass.byName('ProviderBuilder'); // ProviderClass.providerBuilder
/// ProviderClass.providerMulti2.className; // 'ProviderMulti2'
/// ```
enum ProviderClass {
  /// `Provider`, `Provider.value`: provides a notifier to its subtree.
  provider(className: 'Provider', scopeNotifierCount: 1),

  /// `ProviderMulti2`: provides two notifiers.
  providerMulti2(className: 'ProviderMulti2', scopeNotifierCount: 2),

  /// `ProviderMulti3`: provides three notifiers.
  providerMulti3(className: 'ProviderMulti3', scopeNotifierCount: 3),

  /// `ProviderMulti4`: provides four notifiers.
  providerMulti4(className: 'ProviderMulti4', scopeNotifierCount: 4),

  /// `ProviderMulti5`: provides five notifiers.
  providerMulti5(className: 'ProviderMulti5', scopeNotifierCount: 5),

  /// `ProviderMulti6`: provides six notifiers.
  providerMulti6(className: 'ProviderMulti6', scopeNotifierCount: 6),

  /// `ProviderBuilder`, `ProviderBuilder.child`: rebuilds when the notifier
  /// notifies, or when its `select` changes.
  providerBuilder(className: 'ProviderBuilder'),

  /// `ProviderPaint`: repaints when the notifier notifies, or when its `select`
  /// changes.
  providerPaint(className: 'ProviderPaint'),

  /// `ProviderOpacity`: updates its opacity when the notifier notifies.
  providerOpacity(className: 'ProviderOpacity'),

  /// `ProviderNotifier`: the base class of the notifiers of an application.
  providerNotifier(className: 'ProviderNotifier'),

  /// `Versioned`: a value that changes in place and counts its changes.
  versioned(className: 'Versioned');

  /// The name of the class, as declared by `provider` and shown in the
  /// diagnostics.
  final String className;

  /// How many notifiers the builder of this scope receives: 1 for
  /// `Provider`, 2 to 6 for `ProviderMulti2` to `ProviderMulti6`, and 0 for
  /// a class that is not a scope.
  final int scopeNotifierCount;

  /// Every class, by name.
  static final Map<String, ProviderClass> _byName = {
    for (final providerClass in values) providerClass.className: providerClass,
  };

  /// The class named [className] in provider, whose builder
  /// receives [scopeNotifierCount] notifiers when it is a scope.
  const ProviderClass({required this.className, this.scopeNotifierCount = 0});

  /// Whether this class is a scope: it provides notifiers to its subtree
  /// through a builder that is built only once.
  bool get isScope => scopeNotifierCount > 0;

  /// The class of `provider` named [className], or null when `provider` declares
  /// no class of that name that the rules know.
  static ProviderClass? byName(String? className) => _byName[className];
}
