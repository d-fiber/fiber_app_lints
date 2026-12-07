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
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_app_lints/src/analysis/types/provider_class.dart';
import 'package:fiber_app_lints/src/analysis/types/type_predicates.dart';

/// The prefix of the URIs of the libraries of provider, which `fiber_app`
/// holds under `lib/src/provider`.
///
/// ```dart
/// uri.startsWith(providerLibraryPrefix); // true for ProviderBuilder
/// ```
const providerLibraryPrefix = 'package:fiber_app/src/provider/';

/// Whether [element] is the class (or mixin, enum...) [providerClass] declared
/// by provider.
///
/// Declarations are matched by name and library URI: the plugin cannot
/// depend on Flutter, so it cannot depend on `provider` either.
bool isProviderClass({
  required InterfaceElement element,
  required ProviderClass providerClass,
}) => element.name == providerClass.className && _isFromProvider(element);

/// The class of provider that [node] creates, with any of its
/// constructors, or null when it creates another class.
///
/// ```dart
/// createdProviderClass(node); // ProviderClass.providerBuilder for ProviderBuilder<T>(...)
/// ```
ProviderClass? createdProviderClass(InstanceCreationExpression node) {
  final element = node.constructorName.type.element;
  if (element is! ClassElement || !_isFromProvider(element)) return null;
  return ProviderClass.byName(element.name);
}

/// The type argument `T` of `ProviderBuilder<T>` / `Provider<T>`, given or
/// inferred, or null when the created type has not exactly one type
/// argument.
InterfaceType? scopeTypeArgument(InstanceCreationExpression node) {
  final type = node.staticType;
  if (type is! InterfaceType || type.typeArguments.length != 1) return null;
  final argument = type.typeArguments.single;
  return argument is InterfaceType ? argument : null;
}

/// Whether [element] extends (or mixes in) `ProviderNotifier`.
///
/// `ProviderNotifier` itself does not count: only its subclasses hold the
/// code of an application.
bool isProviderNotifierSubclass(InterfaceElement element) =>
    element.allSupertypes.any(
      (supertype) => isProviderClass(
        element: supertype.element,
        providerClass: ProviderClass.providerNotifier,
      ),
    );

/// Whether [type] implements `Versioned` of `provider` (a class of the
/// application).
///
/// Such a value changes in place, but `select` compares it by its `version`,
/// so it can be selected as a whole.
bool isVersioned(DartType? type) =>
    type is InterfaceType &&
    typeOrSupertypeMatches(
      type: type,
      test: (supertype) => isProviderClass(
        element: supertype.element,
        providerClass: ProviderClass.versioned,
      ),
    );

/// Whether [element] is declared by a library of provider.
bool _isFromProvider(InterfaceElement element) =>
    element.library.uri.toString().startsWith(providerLibraryPrefix);
