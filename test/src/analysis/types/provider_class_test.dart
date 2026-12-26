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

import 'package:fiber_app_lints/src/analysis/types/provider_class.dart';
import 'package:test/test.dart';

void main() {
  test('Provider and ProviderMultiN are scopes of 1 to 6 notifiers', () {
    // Arrange
    const scopes = [
      ProviderClass.provider,
      ProviderClass.providerMulti2,
      ProviderClass.providerMulti3,
      ProviderClass.providerMulti4,
      ProviderClass.providerMulti5,
      ProviderClass.providerMulti6,
    ];

    // Act
    final counts = scopes.map((scope) => scope.scopeNotifierCount).toList();

    // Assert
    expect(counts, [1, 2, 3, 4, 5, 6]);
    expect(scopes.every((scope) => scope.isScope), isTrue);
  });

  test('the consumers, ProviderNotifier and Versioned are not scopes', () {
    // Arrange
    const others = [
      ProviderClass.providerBuilder,
      ProviderClass.providerPaint,
      ProviderClass.providerOpacity,
      ProviderClass.providerNotifier,
      ProviderClass.versioned,
    ];

    // Act
    final scopes = others.where((providerClass) => providerClass.isScope);

    // Assert
    expect(scopes, isEmpty);
  });

  test('byName finds a class by the name provider declares', () {
    // Arrange
    const name = 'ProviderMulti2';

    // Act
    final found = ProviderClass.byName(name);

    // Assert
    expect(found, ProviderClass.providerMulti2);
    expect(ProviderClass.byName('Consumer'), isNull);
  });
}
