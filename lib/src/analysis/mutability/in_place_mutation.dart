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

import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/types/provider_declarations.dart';
import 'package:fiber_app_lints/src/analysis/types/type_predicates.dart';

/// Why a value of [type] can change in place while keeping its identity
/// (`'User.name' is not final`, `a List can be changed in place`), or null
/// when it cannot or when it is unknown.
///
/// A value that changes in place looks unchanged to `select`, so the rules
/// need to know which ones can.
///
/// Primitives, `String`, enums, `DateTime`, `Duration` and the SDK and
/// Flutter value types cannot. Collections and `Versioned` values can. A
/// class of the app cannot when all its fields are `final` and immutable and
/// it has no setter.
///
/// ```dart
/// inPlaceMutation(listOfInt); // 'a List can be changed in place'
/// inPlaceMutation(userType); // "'User.name' is not final"
/// inPlaceMutation(stringType); // null
/// ```
String? inPlaceMutation(DartType? type) => _mutationOf(type: type, seen: null);

/// [inPlaceMutation], skipping the classes of [seen] so that a class that
/// refers to itself does not loop.
String? _mutationOf({
  required DartType? type,
  required Set<InterfaceElement>? seen,
}) {
  if (type is RecordType) {
    for (final field in [...type.positionalFields, ...type.namedFields]) {
      final reason = _mutationOf(type: field.type, seen: seen);
      if (reason != null) return reason;
    }
    return null;
  }
  if (type is! InterfaceType) return null;
  if (isCollectionType(type)) {
    return 'a ${type.element.name} can be changed in place';
  }
  if (isVersioned(type)) {
    return 'a ${type.element.name} changes in place (it is Versioned)';
  }
  final element = type.element;
  if (element is EnumElement || ProviderFile.isFramework(element)) return null;
  final visited = seen ?? {};
  if (!visited.add(element)) return null;
  for (final supertype in typeAndSupertypes(type)) {
    if (ProviderFile.isFramework(supertype.element)) continue;
    final reason =
        _fieldMutation(owner: supertype.element, seen: visited) ??
        _setterMutation(supertype.element);
    if (reason != null) return reason;
  }
  return null;
}

/// Why one of the instance fields declared by [owner] makes it mutable, or
/// null.
String? _fieldMutation({
  required InterfaceElement owner,
  required Set<InterfaceElement> seen,
}) {
  for (final field in owner.fields) {
    if (field.isStatic || !field.isOriginDeclaration) continue;
    final name = '${owner.name}.${field.name}';
    if (!field.isFinal) return "'$name' is not final";
    final fieldType = field.type;
    if (fieldType is InterfaceType && isCollectionType(fieldType)) {
      return "'$name' is a ${fieldType.element.name}";
    }
    if (_mutationOf(type: fieldType, seen: seen) != null)
      return "'$name' is mutable";
  }
  return null;
}

/// Why an instance setter declared by [owner] makes it mutable, or null.
String? _setterMutation(InterfaceElement owner) {
  for (final setter in owner.setters) {
    if (setter.isStatic || !setter.isOriginDeclaration) continue;
    return "'${owner.name}' has a setter '${setter.displayName}'";
  }
  return null;
}
