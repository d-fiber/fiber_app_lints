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
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/types/type_predicates.dart';

/// The correction for a mutable object selected as a whole: select up to
/// three of the public fields of [value] in a list instead.
///
/// ```dart
/// fieldsCorrection(user); // Select the fields you display, in a list: [p.user.name, p.user.age].
/// ```
String fieldsCorrection(Expression value) {
  final type = value.staticType;
  final names = _publicFields(type).take(3);
  if (names.isEmpty) return 'Select the values you display instead.';
  final source = value.toSource();
  final dot = type?.nullabilitySuffix == NullabilitySuffix.question
      ? '?.'
      : '.';
  return 'Select the fields you display, in a list: '
      '[${names.map((name) => '$source$dot$name').join(', ')}].';
}

/// The public instance fields of [type], declared by its class or by the
/// application's superclasses.
List<String> _publicFields(DartType? type) {
  if (type is! InterfaceType) return const [];
  final names = <String>[];
  for (final supertype in typeAndSupertypes(type)) {
    if (ProviderFile.isFramework(supertype.element)) continue;
    for (final field in supertype.element.fields) {
      final name = field.name;
      if (field.isStatic || !field.isOriginDeclaration || name == null) {
        continue;
      }
      if (field.isPrivate || names.contains(name)) continue;
      names.add(name);
    }
  }
  return names;
}
