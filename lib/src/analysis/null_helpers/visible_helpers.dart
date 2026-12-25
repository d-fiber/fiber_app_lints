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
import 'package:fiber_app_lints/src/analysis/null_helpers/null_helper_finding.dart';

/// Which helpers a file sees, by the extensions of fiber_app it imports.
///
/// ```dart
/// VisibleHelpers(fragment).seesString(); // true when it imports fiber_app
/// ```
final class VisibleHelpers {
  /// The file, with what it imports.
  final LibraryFragment fragment;

  /// The helpers [fragment] sees.
  VisibleHelpers(this.fragment);

  /// Whether the file sees [extension], an extension of fiber_app, from
  /// outside fiber_app.
  bool sees(String extension) {
    final element = fragment.scope.lookup(extension).getter;
    return element is ExtensionElement &&
        element.library.uri.toString().startsWith(NullHelperFinding.library) &&
        fragment.element.uri.toString().startsWith(NullHelperFinding.library) == false;
  }

  /// Whether the file sees the helpers of a text that may be `null`.
  bool seesString() => sees('NullableStringExtension');

  /// Whether the file sees the helpers of a blank text.
  bool seesBlank() => sees('StringBlankExtension');

  /// Whether the file sees the helpers of a list that may be `null`.
  bool seesList() => sees('NullableListExtension');

  /// Whether the file sees the helpers of a whole number that may be `null`.
  bool seesInt() => sees('NullableIntExtension');

  /// Whether the file sees the helpers of a decimal number that may be `null`.
  bool seesDouble() => sees('NullableDoubleExtension');
}
