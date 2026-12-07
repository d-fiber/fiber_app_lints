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
import 'package:fiber_app_lints/src/analysis/reads/read_path.dart';

/// The longest getter chain read from [root], or null when [root] is not
/// followed by a getter.
///
/// The chain stops at a cascade, a method or a setter: in
/// `p.state.count = 1`, `count` is written, not read.
ReadPath? readPathFrom(SimpleIdentifier root) {
  final segments = <String>[];
  final getters = <GetterElement>[];
  Expression current = root;
  while (true) {
    final next = _nextGetter(current);
    if (next == null) break;
    final name = next.name;
    final element = name.element;
    if (element is! GetterElement || name.inSetterContext()) break;
    segments.add(name.name);
    getters.add(element);
    current = next.access;
  }
  if (segments.isEmpty) return null;
  return ReadPath(
    root: root,
    node: current,
    segments: segments,
    getters: getters,
  );
}

/// The property access whose target is [target] and the name it reads, or
/// null when [target] is not the target of a property access (or is the
/// target of a cascade section).
_GetterStep? _nextGetter(Expression target) {
  final carrier = _throughNullChecks(target);
  return switch (carrier.parent) {
    final PrefixedIdentifier access when access.prefix == carrier =>
      _GetterStep(access: access, name: access.identifier),
    final PropertyAccess access
        when access.target == carrier && !access.isCascaded =>
      _GetterStep(access: access, name: access.propertyName),
    _ => null,
  };
}

/// [target] with the `!` and the parentheses around it, so that
/// `p.state.owner!.name` and `(p.state.owner)!.name` read `name` of
/// `owner`, like `p.state.owner?.name` does.
Expression _throughNullChecks(Expression target) {
  var carrier = target;
  while (true) {
    final parent = carrier.parent;
    if (parent is PostfixExpression &&
        parent.operator.lexeme == '!' &&
        parent.operand == carrier) {
      carrier = parent;
    } else if (parent is ParenthesizedExpression) {
      carrier = parent;
    } else {
      return carrier;
    }
  }
}

/// One step of a getter chain: the property access and the name it reads.
final class _GetterStep {
  /// The property access or prefixed identifier that reads [name].
  final Expression access;

  /// The name of the getter read by [access].
  final SimpleIdentifier name;

  /// Creates the step of [access] reading [name].
  const _GetterStep({required this.access, required this.name});
}
