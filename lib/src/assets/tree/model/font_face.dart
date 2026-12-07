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

/// What one font file holds: its family, its weight and whether it is
/// italic, as `pubspec.yaml` declares it under `flutter: fonts:`.
///
/// ```dart
/// const FontFace(family: 'Poppins', weight: 700, isItalic: true);
/// // - asset: assets/fonts/Poppins-BoldItalic.ttf
/// //   weight: 700
/// //   style: italic
/// ```
@immutable
final class FontFace {
  /// The weight Flutter uses when a file does not say one.
  static const int regularWeight = 400;

  /// The family, as the text styles of the app name it (`Poppins`).
  final String family;

  /// The weight, a hundred from 100 (thin) to 900 (black).
  final int weight;

  /// Whether the letters slant, as in `Poppins-Italic.ttf`.
  final bool isItalic;

  /// Creates the face of [family] at [weight], italic when [isItalic].
  const FontFace({
    required this.family,
    this.weight = regularWeight,
    this.isItalic = false,
  });

  @override
  bool operator ==(Object other) =>
      other is FontFace &&
      other.family == family &&
      other.weight == weight &&
      other.isItalic == isItalic;

  @override
  int get hashCode => Object.hash(family, weight, isItalic);

  @override
  String toString() => '$family $weight${isItalic ? ' italic' : ''}';
}
