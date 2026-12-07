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

import 'package:meta/meta.dart';

/// A change of one part of a text: [length] code units at [offset] become
/// [replacement].
///
/// ```dart
/// SourceReplacement(offset: 12, length: 5, replacement: 'common')
/// ```
@immutable
final class SourceReplacement {
  /// Where the replaced part starts.
  final int offset;

  /// How long the replaced part is.
  final int length;

  /// What takes its place.
  final String replacement;

  /// The replacement of [length] code units at [offset] by [replacement].
  const SourceReplacement({
    required this.offset,
    required this.length,
    required this.replacement,
  });

  /// [text] with every one of [replacements] made. They must not overlap.
  static String applied({
    required String text,
    required List<SourceReplacement> replacements,
  }) {
    final sorted = replacements.toList()
      ..sort((first, second) => second.offset.compareTo(first.offset));
    var result = text;
    for (final replacement in sorted) {
      result = result.replaceRange(
        replacement.offset,
        replacement.offset + replacement.length,
        replacement.replacement,
      );
    }
    return result;
  }
}
