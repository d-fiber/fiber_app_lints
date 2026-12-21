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
import 'package:analyzer/dart/element/element.dart';
import 'package:fiber_app_lints/src/analysis/mutability/in_place_mutation.dart';
import 'package:fiber_app_lints/src/analysis/reads/computed_getter.dart';
import 'package:fiber_app_lints/src/analysis/types/provider_declarations.dart';
import 'package:fiber_app_lints/src/analysis/types/type_predicates.dart';

/// A maximal chain of getter reads rooted at the notifier, such as
/// `p.state.title`.
///
/// The rules compare these chains to tell what a builder depends on: a
/// `select` that returns `p.state` covers a builder that reads
/// `p.state.title`, and a chain of `final` fields never needs to be
/// selected.
final class ReadPath {
  /// The identifier that refers to the notifier (`p`).
  final SimpleIdentifier root;

  /// The outermost expression of the chain (`p.state.title`).
  final Expression node;

  /// The names of the getters, from the notifier: `['state', 'title']`.
  final List<String> segments;

  /// The resolved getters, in the order of [segments].
  final List<GetterElement> getters;

  /// A chain read from [root] up to [node], through [getters] whose names
  /// are [segments].
  const ReadPath({required this.root, required this.node, required this.segments, required this.getters});

  /// The getter names joined with dots (`state.title`): two reads of the
  /// same chain have the same key.
  String get key => segments.join('.');

  /// Whether this value cannot go stale.
  ///
  /// True for a chain of `final` fields only (`provider.controller`,
  /// `provider.config.apiUrl`) and for listenables, streams, sinks, futures
  /// and keys, which are meant to be listened to or compared by identity. A
  /// `final` field holding a `Versioned` value is not stable: the value
  /// changes in place.
  bool get isStable =>
      (getters.every(_isFinalField) && !isVersioned(node.staticType)) || isListenableType(node.staticType);

  /// Whether a `select` does not need this value.
  ///
  /// Like [isStable], except that a `final` chain to a value that changes in
  /// place (a `List`, one of the application's mutable objects) is not:
  /// what the builder shows of it can change while the reference stays the
  /// same.
  bool get isStableValue =>
      isListenableType(node.staticType) || (getters.every(_isFinalField) && inPlaceMutation(node.staticType) == null);

  /// The same chain rooted at [name], keeping null-aware accesses:
  /// `p.user?.name` with [name] `provider` gives `provider.user?.name`.
  String rootedAt(String name) => name + node.toSource().substring(root.name.length);

  /// Whether a dependency on this path also covers [other]: `state` covers
  /// `state.title`.
  bool covers(ReadPath other) {
    if (other.segments.length < segments.length) return false;
    for (var i = 0; i < segments.length; i++) {
      if (segments[i] != other.segments[i]) return false;
    }
    return true;
  }
}

/// Whether [getter] reads a `final` field.
///
/// An explicit `get x => ...` has a synthetic variable: its value can
/// change, so it does not count, unless it only reads `final` fields
/// ([isComputedFromFinals]).
bool _isFinalField(GetterElement getter) {
  final variable = getter.variable;
  if (variable.isOriginDeclaration) return variable.isFinal;
  return isComputedFromFinals(getter);
}
