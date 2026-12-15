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

import 'package:fiber_app_lints/assets.dart';
import 'package:test/test.dart';

import '../../../support/assets/fixtures.dart';

void main() {
  group('fontFaceOf', () {
    test('reads the family, the weight and the style of a regular font', () {
      // Arrange
      final bytes = fixtureBytes('fonts/Poppins-Regular.ttf');

      // Act
      final face = fontFaceOf(bytes: bytes, fileName: 'Poppins-Regular.ttf');

      // Assert
      expect(face, const FontFace(family: 'Poppins'));
    });

    test('reads the weight of a bold TrueType and OpenType font', () {
      // Arrange
      final truetype = fixtureBytes('fonts/Poppins-Bold.ttf');
      final opentype = fixtureBytes('fonts/Poppins-Bold.otf');

      // Act
      final faces = [
        fontFaceOf(bytes: truetype, fileName: 'Poppins-Bold.ttf'),
        fontFaceOf(bytes: opentype, fileName: 'Poppins-Bold.otf'),
      ];

      // Assert
      expect(faces, [const FontFace(family: 'Poppins', weight: 700), const FontFace(family: 'Poppins', weight: 700)]);
    });

    test('takes the typographic family that groups the weights beyond bold', () {
      // Arrange
      final bytes = fixtureBytes('fonts/Poppins-SemiBoldItalic.ttf');

      // Act
      final face = fontFaceOf(bytes: bytes, fileName: 'Poppins-SemiBoldItalic.ttf');

      // Assert
      expect(
        face,
        const FontFace(family: 'Poppins', weight: 600, isItalic: true),
        reason: 'the legacy family of this file is "Poppins SemiBold"',
      );
    });

    test('believes the tables of the file over its name', () {
      // Arrange
      final bytes = fixtureBytes('fonts/Poppins-SemiBoldItalic.ttf');

      // Act
      final face = fontFaceOf(bytes: bytes, fileName: 'Brand-Light.ttf');

      // Assert
      expect(face, const FontFace(family: 'Poppins', weight: 600, isItalic: true));
    });

    test('falls back on the name of a file it cannot read as a font', () {
      // Arrange
      final bytes = [0, 1, 2, 3];

      // Act
      final face = fontFaceOf(bytes: bytes, fileName: 'Inter-BoldItalic.ttf');

      // Assert
      expect(face, const FontFace(family: 'Inter', weight: 700, isItalic: true));
    });
  });

  group('fontFaceOfName', () {
    test('reads the usual names of font files', () {
      // Arrange
      const names = {
        'Inter-Regular.ttf': FontFace(family: 'Inter'),
        'Inter-Bold.ttf': FontFace(family: 'Inter', weight: 700),
        'Inter-Italic.otf': FontFace(family: 'Inter', isItalic: true),
        'Inter-ExtraLightItalic.ttf': FontFace(family: 'Inter', weight: 200, isItalic: true),
        'Inter-Black.ttf': FontFace(family: 'Inter', weight: 900),
        'Inter[wght].ttf': FontFace(family: 'Inter'),
        'Roboto_Mono-Light.otf': FontFace(family: 'Roboto Mono', weight: 300),
        'Brand.ttf': FontFace(family: 'Brand'),
        'Noto-Sans-Display.ttf': FontFace(family: 'Noto-Sans-Display'),
      };

      // Act
      final faces = {for (final name in names.keys) name: fontFaceOfName(name)};

      // Assert
      expect(faces, names);
    });
  });
}
