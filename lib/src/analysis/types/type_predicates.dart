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

import 'package:analyzer/dart/element/type.dart';

/// [type] followed by all its supertypes, so that a check on a class also
/// applies to the classes it extends, implements or mixes in.
List<InterfaceType> typeAndSupertypes(InterfaceType type) => [
  type,
  ...type.allSupertypes,
];

/// Whether [test] holds for [type] or for one of its supertypes.
///
/// Gives the same answer as `typeAndSupertypes(type).any(test)`, without
/// building a list.
bool typeOrSupertypeMatches({
  required InterfaceType type,
  required bool Function(InterfaceType type) test,
}) => test(type) || type.allSupertypes.any(test);

/// Whether [type] is meant to be listened to rather than read: a
/// `Listenable`, `Stream`, `Sink`, `Future` or `Key` (or a subtype).
///
/// A reference to such a value cannot go stale: the widget subscribes to it,
/// or compares it by identity.
bool isListenableType(DartType? type) {
  if (type is! InterfaceType) return false;
  const names = {'Listenable', 'Stream', 'Sink', 'Future', 'Key'};
  return typeOrSupertypeMatches(
    type: type,
    test: (supertype) => names.contains(supertype.element.name),
  );
}

/// Whether [type] is a `List`, `Set`, `Map`, `Iterable` or a subtype.
bool isCollectionType(DartType? type) {
  if (type is! InterfaceType) return false;
  return typeOrSupertypeMatches(
    type: type,
    test: (supertype) =>
        supertype.isDartCoreIterable || supertype.isDartCoreMap,
  );
}

/// Whether [type] is a `Widget`, or a generic type with a widget among its
/// type arguments (`List<Widget>`, `Iterable<PopupMenuEntry<T>>`...).
bool isWidgetLike(DartType type) {
  if (type is! InterfaceType) return false;
  if (_isWidget(type)) return true;
  return type.typeArguments.any(isWidgetLike);
}

/// Whether [type] is, or extends, `Widget`.
bool _isWidget(InterfaceType type) => typeOrSupertypeMatches(
  type: type,
  test: (supertype) => supertype.element.name == 'Widget',
);
