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

/// Where an element comes from: Flutter, or the code a Fiber project
/// generates.
final class FlutterElement {
  const FlutterElement._();

  /// The libraries of Flutter: its own, and `material_ui` and
  /// `cupertino_ui`, where its Material and Cupertino widgets now live.
  static const List<String> libraries = <String>['package:flutter/', 'package:material_ui/', 'package:cupertino_ui/'];

  /// Whether [element] is declared by Flutter, Material and Cupertino
  /// included: `Colors` of `material_ui` is a color of Flutter.
  static bool isFlutter(Element element) {
    final uri = element.library?.uri.toString();
    return uri != null && libraries.any(uri.startsWith);
  }

  /// Whether [element] is the Flutter class named [name].
  static bool isFlutterClass({required Element element, required String name}) =>
      element is InterfaceElement && element.name == name && isFlutter(element);

  /// Whether [element] is a widget, or the `State` of one.
  static bool isView(InterfaceElement element) => element.allSupertypes.any(
    (type) =>
        isFlutterClass(element: type.element, name: 'Widget') || isFlutterClass(element: type.element, name: 'State'),
  );

  /// The controllers of Flutter a view or a widget does not create: they
  /// hold a state, which belongs to the provider.
  static const Set<String> controllers = <String>{
    'TextEditingController',
    'FocusNode',
    'ScrollController',
    'PageController',
    'TabController',
    'AnimationController',
  };

  /// Whether [element] is one of the [controllers] of Flutter, or extends
  /// one.
  static bool isController(Element element) =>
      element is InterfaceElement &&
      <InterfaceElement>[
        element,
        for (final type in element.allSupertypes) type.element,
      ].any((candidate) => controllers.contains(candidate.name) && isFlutter(candidate));

  /// The classes of Flutter, and `Color` of `dart:ui`, that only describe
  /// how something looks, as a widget does.
  static const Set<String> looks = <String>{
    'Color',
    'IconData',
    'TextStyle',
    'Decoration',
    'EdgeInsetsGeometry',
    'BorderRadiusGeometry',
    'Gradient',
    'ImageProvider',
    'InlineSpan',
  };

  /// What [element] is for a screen, `widget` or one of [looks] such as
  /// `Decoration` for a `BoxDecoration`, or `null` when it is not about
  /// how a screen looks.
  static String? lookOf(InterfaceElement element) {
    final kinds = <InterfaceElement>[element, for (final type in element.allSupertypes) type.element];
    for (final kind in kinds) {
      if (isFlutterClass(element: kind, name: 'Widget') || isFlutterClass(element: kind, name: 'State')) {
        return 'widget';
      }
    }
    for (final kind in kinds) {
      final name = kind.name;
      if (name != null && looks.contains(name) && (isFlutter(kind) || kind.library.uri.toString() == 'dart:ui')) {
        return name;
      }
    }
    return null;
  }

  /// Whether [element] is the class `Services` that `fiber services`
  /// generates in `lib/gen/services.g.dart`.
  static bool isGeneratedServices(Element element) =>
      element is ClassElement &&
      element.name == 'Services' &&
      (element.library.uri.path.endsWith('/gen/services.g.dart'));
}
