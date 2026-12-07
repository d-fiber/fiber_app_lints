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
import 'package:fiber_app_lints/src/analysis/ast/named_arguments.dart';
import 'package:fiber_app_lints/src/analysis/consumers/consumer_kind.dart';
import 'package:fiber_app_lints/src/analysis/types/provider_declarations.dart';

/// A `ProviderBuilder`, `ProviderBuilder.child` or `ProviderPaint` created
/// in the code under analysis.
///
/// The rules about `select` read the same three things on each of them: the
/// closure that reads the notifier, the `select:` argument, and the words
/// that describe what the widget does when it updates.
final class ScopeConsumer {
  /// The creation of the widget.
  final InstanceCreationExpression node;

  /// Which widget [node] creates.
  final ConsumerKind kind;

  const ScopeConsumer._({required this.node, required this.kind});

  /// The `builder:` or `painter:` argument, or null when it is not given.
  NamedArgument? get callbackArgument =>
      namedArgument(node: node, name: kind.callbackName);

  /// The closure given as `builder:` or `painter:`, or null when it is not a
  /// closure (a tear-off, a variable).
  FunctionExpression? get callback {
    final expression = callbackArgument?.argumentExpression;
    return expression is FunctionExpression ? expression : null;
  }

  /// The value of the `select:` argument, or null when it is not given.
  Expression? get select => namedArgumentValue(node: node, name: 'select');

  /// [node] as a consumer, or null when it is not one of the consumers of
  /// provider.
  static ScopeConsumer? of(InstanceCreationExpression node) {
    final kind = ConsumerKind.of(createdProviderClass(node));
    return kind == null ? null : ScopeConsumer._(node: node, kind: kind);
  }

  /// The nearest consumer that is [node] or one of its ancestors, or null.
  static ScopeConsumer? enclosing(AstNode? node) {
    for (var ancestor = node; ancestor != null; ancestor = ancestor.parent) {
      if (ancestor is InstanceCreationExpression) {
        final consumer = ScopeConsumer.of(ancestor);
        if (consumer != null) return consumer;
      }
    }
    return null;
  }
}
