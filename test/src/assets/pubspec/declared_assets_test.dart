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

const String _pubspec = '''
name: app
flutter:
  assets:
    - ./assets//images/
    - assets/data.json
    - path: assets/flavor/
      flavors: [free]
    - 42
  fonts:
    - family: Poppins
      fonts:
        - asset: assets/fonts/./Poppins-Regular.ttf
        - asset: assets/fonts/Poppins-Bold.ttf
          weight: 700
        - weight: 400
    - family: Mono
      fonts:
        - asset: assets/fonts/Mono.ttf
    - not a family
  shaders:
    - assets/shaders/../shaders/blur.frag
    - 7
''';

void main() {
  test('assetEntryPathsOf keeps the index of every entry, normalized', () {
    // Arrange
    const yaml = _pubspec;

    // Act
    final paths = assetEntryPathsOf(yaml);

    // Assert
    expect(paths, ['assets/images/', 'assets/data.json', 'assets/flavor/', null]);
  });

  test('assetEntryPathsOf is empty for a pubspec without assets', () {
    // Arrange
    const yaml = 'name: app\nflutter:\n  uses-material-design: true\n';

    // Act
    final paths = assetEntryPathsOf(yaml);

    // Assert
    expect(paths, isEmpty);
  });

  test('declaredAssets drops the entries without a path', () {
    // Arrange
    const yaml = _pubspec;

    // Act
    final assets = declaredAssets(yaml);

    // Assert
    expect(assets, {'assets/images/', 'assets/data.json', 'assets/flavor/'});
  });

  test('declaredFontFamilies gives the family of each font file', () {
    // Arrange
    const yaml = _pubspec;

    // Act
    final families = declaredFontFamilies(yaml);

    // Assert
    expect(families, {
      'assets/fonts/Poppins-Regular.ttf': 'Poppins',
      'assets/fonts/Poppins-Bold.ttf': 'Poppins',
      'assets/fonts/Mono.ttf': 'Mono',
    });
  });

  test('fontAssets gives the font files the app already ships', () {
    // Arrange
    const yaml = _pubspec;

    // Act
    final fonts = fontAssets(yaml);

    // Assert
    expect(fonts, {'assets/fonts/Poppins-Regular.ttf', 'assets/fonts/Poppins-Bold.ttf', 'assets/fonts/Mono.ttf'});
  });

  test('declaredShaders gives the paths of the shaders, normalized', () {
    // Arrange
    const yaml = _pubspec;

    // Act
    final shaders = declaredShaders(yaml);

    // Assert
    expect(shaders, {'assets/shaders/blur.frag'});
  });

  test('a pubspec without fonts or shaders declares none', () {
    // Arrange
    const yaml = 'name: app\n';

    // Act
    final fonts = fontAssets(yaml);
    final shaders = declaredShaders(yaml);

    // Assert
    expect(fonts, isEmpty);
    expect(shaders, isEmpty);
  });
}
