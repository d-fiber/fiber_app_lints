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
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_app_lints/src/analysis/mutability/in_place_mutation.dart';
import 'package:fiber_app_lints/src/analysis/select/fields_correction.dart';
import 'package:fiber_app_lints/src/analysis/types/provider_declarations.dart';
import 'package:fiber_app_lints/src/analysis/types/type_predicates.dart';

/// Why a value returned by a `select` cannot tell a change: a record always
/// looks changed, a mutable object or a listenable never does.
///
/// `select_mutable_object` reports it with [reason] and [correctionFor], and
/// `prefer_provider_select` stays silent when a selected value has one.
sealed class SelectIssue {
  /// The explanation shown in the diagnostic, without a final period:
  /// `a record is never equal to the previous one, so ...`.
  final String reason;

  /// An issue explained by [reason].
  const SelectIssue(this.reason);

  /// The correction message shown when the selected [value] has this
  /// issue.
  String correctionFor(Expression value);

  /// The issue of a value of [type], or null when [type] works as a
  /// selection.
  static SelectIssue? of(DartType? type) {
    if (type is RecordType) return const RecordSelectIssue();
    if (type is! InterfaceType) return null;
    if (typeOrSupertypeMatches(
      type: type,
      test: (supertype) => supertype.element.name == 'Listenable',
    )) {
      return ListenableSelectIssue(type.element.name);
    }
    // Compared by version: a change made in place is seen.
    if (isVersioned(type)) return null;
    if (isCollectionType(type) || _isMapEntry(type)) {
      return _elementsIssue(type);
    }
    final mutation = inPlaceMutation(type);
    return mutation == null ? null : MutableObjectSelectIssue(mutation);
  }

  /// The issue of the first element type of `collection` that does not
  /// work as a selection, or null when every element type works.
  /// Whether [type] is a `MapEntry`, whose key and value are compared one
  /// by one, like the elements of a collection.
  static bool _isMapEntry(InterfaceType type) =>
      type.element.name == 'MapEntry' && type.element.library.isDartCore;

  static SelectIssue? _elementsIssue(InterfaceType collection) {
    for (final argument in collection.typeArguments) {
      final inner = SelectIssue.of(argument);
      if (inner == null) continue;
      if (inner is RecordSelectIssue) {
        return const ElementsSelectIssue.records();
      }
      return ElementsSelectIssue.byIdentity(
        inPlaceMutation(argument) ?? argument.element?.name,
      );
    }
    return null;
  }
}

/// A record: never equal to the previous one, so the widget updates on
/// every `notifyListeners()`.
final class RecordSelectIssue extends SelectIssue {
  /// The issue of any record.
  const RecordSelectIssue()
    : super(
        'a record is never equal to the previous one, so the widget '
        'updates on every notifyListeners()',
      );

  @override
  String correctionFor(Expression value) =>
      'Return its fields in a list instead.';
}

/// A record written as a literal in the `select` (`(p.state.a, p.state.b)`):
/// never equal to the previous one, like any record, and its fields can be
/// returned in a list as they are.
final class RecordLiteralSelectIssue extends SelectIssue {
  /// The source of each field of the literal, in order, names left out.
  final List<String> fieldSources;

  /// The issue of [literal].
  RecordLiteralSelectIssue(RecordLiteral literal)
    : fieldSources = [
        for (final field in literal.fields) field.fieldExpression.toSource(),
      ],
      super(
        'a record is never equal to the previous one, so the widget '
        'updates on every notifyListeners(), as if there were no select',
      );

  @override
  String correctionFor(Expression value) =>
      'Return a list instead: [${fieldSources.join(', ')}].';
}

/// A `Listenable` (the notifier itself, a controller...): the same instance
/// before and after a change.
final class ListenableSelectIssue extends SelectIssue {
  /// The issue of a listenable of class [className].
  ListenableSelectIssue(String? className)
    : super(
        'it is a $className, the same instance before and after '
        'a change: the widget never updates (stale UI)',
      );

  @override
  String correctionFor(Expression value) =>
      'Select the values you display instead.';
}

/// One of the application's mutable objects (`p.state.user`): the same
/// instance before and after a change.
final class MutableObjectSelectIssue extends SelectIssue {
  /// The issue of an object that is mutable because of [mutation]
  /// (`'User.name' is not final`).
  MutableObjectSelectIssue(String mutation)
    : super(
        'it is a mutable object ($mutation), the same instance before and '
        'after a change: the widget never updates (stale UI)',
      );

  @override
  String correctionFor(Expression value) => fieldsCorrection(value);
}

/// A collection whose elements are records or mutable objects.
final class ElementsSelectIssue extends SelectIssue {
  /// A collection of records, compared as always changed.
  const ElementsSelectIssue.records()
    : super(
        'its elements are records, never equal to the previous ones: '
        'the widget updates on every notifyListeners()',
      );

  /// A collection of objects compared by identity; [mutation] says why an
  /// element can change in place, or names its class.
  ElementsSelectIssue.byIdentity(String? mutation)
    : super(
        'its elements are compared by identity ($mutation): a change '
        'made inside an element is not seen (stale UI)',
      );

  @override
  String correctionFor(Expression value) =>
      'Select the fields of the elements you display instead, e.g. '
      '[for (final e in ${value.toSource()}) e.name].';
}
