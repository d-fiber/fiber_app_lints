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
  test('an exported animation is a Lottie animation', () {
    // Arrange
    final text = String.fromCharCodes(fixtureBytes('lottie/dot.json'));

    // Act
    final isLottie = isLottieAnimation(text);

    // Assert
    expect(isLottie, isTrue);
  });

  test('data is not a Lottie animation, even with some of its keys', () {
    // Arrange
    const texts = [
      '[{"id": 1}]',
      '{"v": 1, "fr": 30, "ip": 0, "op": 60}',
      '{"name": "shop", "layers": []}',
      '"text"',
      '{"v": 1,',
      '',
    ];

    // Act
    final results = [for (final text in texts) isLottieAnimation(text)];

    // Assert
    expect(results, everyElement(isFalse));
  });
}
