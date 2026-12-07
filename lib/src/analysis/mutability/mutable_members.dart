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
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/types/provider_declarations.dart';
import 'package:fiber_app_lints/src/analysis/types/type_predicates.dart';

/// The public getters of [type], fields included, whose value can change.
///
/// Left out: `final` fields (except `Versioned` values, which change in
/// place), listenables and streams, and the
/// members inherited from the SDK, Flutter or `provider`
/// (`hasListeners`...).
///
/// `prefer_provider_select` uses it to tell whether a `select` would skip
/// any rebuild: when the builder reads every mutable member, it would not.
Set<String> mutableMembers(InterfaceType type) {
  final names = <String>{};
  for (final supertype in typeAndSupertypes(type)) {
    if (ProviderFile.isFramework(supertype.element)) continue;
    for (final getter in supertype.element.getters) {
      final name = getter.name;
      if (name == null || getter.isStatic || getter.isPrivate) continue;
      final variable = getter.variable;
      final valueType = getter.returnType;
      final isUnchangingField =
          variable.isOriginDeclaration &&
          variable.isFinal &&
          !isVersioned(valueType);
      if (isUnchangingField || isListenableType(valueType)) continue;
      names.add(name);
    }
  }
  return names;
}
