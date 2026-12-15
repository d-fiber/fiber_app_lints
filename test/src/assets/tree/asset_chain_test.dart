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

void main() {
  test('a member chain follows its parent with a dot', () {
    // Arrange
    const images = AssetChain('Assets.images');

    // Act
    final logo = images.member('logo');

    // Assert
    expect(logo, 'Assets.images.logo');
  });

  test('the starts of a chain are its holders, the shortest first', () {
    // Arrange
    const chain = AssetChain('Assets.images.logo.png');

    // Act
    final starts = chain.starts.toList();

    // Assert
    expect(starts, ['Assets', 'Assets.images', 'Assets.images.logo']);
  });

  test('the root chain has no start and no member', () {
    // Arrange
    const chain = AssetChain.root;

    // Act
    final starts = chain.starts.toList();

    // Assert
    expect(starts, isEmpty);
    expect(chain.members, isEmpty);
  });

  test('the members of a chain are its parts after Assets', () {
    // Arrange
    const chain = AssetChain('Assets.images.logo');

    // Act
    final members = chain.members.toList();

    // Assert
    expect(members, ['images', 'logo']);
  });
}
