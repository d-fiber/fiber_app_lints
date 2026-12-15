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

const AssetFile _logo = AssetFile(
  name: 'png',
  chain: AssetChain('Assets.images.logo.png'),
  path: AssetPath('assets/images/logo.png'),
);

void main() {
  test('a chain covers its file, alone or followed by more', () {
    // Arrange
    final exact = ReachedChains()..add(_logo.chain);
    final longer = ReachedChains()..add(const AssetChain('Assets.images.logo.png.length'));

    // Act
    final coverage = [exact.covers(_logo), longer.covers(_logo)];

    // Assert
    expect(coverage, [isTrue, isTrue]);
  });

  test('a chain covers every file of its folder or group', () {
    // Arrange
    final folder = ReachedChains()..add(const AssetChain('Assets.images'));
    final group = ReachedChains()..add(const AssetChain('Assets.images.logo'));

    // Act
    final coverage = [folder.covers(_logo), group.covers(_logo)];

    // Assert
    expect(coverage, [isTrue, isTrue]);
  });

  test('the bare Assets and a sibling chain cover nothing', () {
    // Arrange
    final chains = ReachedChains()
      ..add(AssetChain.root)
      ..add(const AssetChain('Assets.images.logo.svg'));

    // Act
    final isCovered = chains.covers(_logo);

    // Assert
    expect(isCovered, isFalse);
  });

  test('a written path covers its file, also from a package', () {
    // Arrange
    final plain = WrittenPaths()..add('assets/images/logo.png');
    final fromPackage = WrittenPaths()..add('packages/shop/assets/images/logo.png');

    // Act
    final coverage = [plain.covers(_logo), fromPackage.covers(_logo)];

    // Assert
    expect(coverage, [isTrue, isTrue]);
  });

  test('the start or the end of an interpolated path covers its files', () {
    // Arrange
    final starts = PathStarts()..add('assets/images/');
    final ends = PathEnds()..add('/logo.png');
    final otherEnd = PathEnds()..add('/logo.svg');

    // Act
    final coverage = [starts.covers(_logo), ends.covers(_logo), otherEnd.covers(_logo)];

    // Assert
    expect(coverage, [isTrue, isTrue, isFalse]);
  });
}
