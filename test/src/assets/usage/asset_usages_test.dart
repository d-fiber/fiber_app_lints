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

import '../../../support/assets/temporary_app.dart';

void main() {
  late AssetFolder root;

  setUp(() {
    root = readAssetTree(
      project: appWith([
        'assets/images/logo.png',
        'assets/images/icons/home.png',
        'assets/images/icons/settings.png',
        'assets/data/config.json',
        'assets/data/menu.json',
        'assets/flags/fr.png',
        'assets/icon.png',
      ]),
      root: 'assets',
    );
  });

  List<String> unused({required String source, Set<String> texts = const {}}) {
    final usages = AssetUsages()
      ..addSource(source)
      ..addTexts(texts);
    return usages.unusedIn(root).map<String>((file) => file.path).toList();
  }

  test('counts a getter, a whole folder, a path and an interpolated path', () {
    // Arrange
    const source = r'''
final a = Assets.images.logo;
final b = Assets.images.icons;
final c = 'assets/data/config.json';
String flag(String code) => 'assets/flags/$code.png';
''';

    // Act
    final result = unused(source: source);

    // Assert
    expect(result, ['assets/icon.png', 'assets/data/menu.json']);
  });

  test('counts a longer chain, a parent folder, not a mere start', () {
    // Arrange
    const source = '''
final a = Assets.images.logo.path;
final b = Assets.data;
final c = Assets.flags.frX;
final d = Assets.iconX;
final e = Assets.images.icons.home.x.y;
''';

    // Act
    final result = unused(source: source);

    // Assert
    expect(result, unorderedEquals(['assets/icon.png', 'assets/images/icons/settings.png', 'assets/flags/fr.png']));
  });

  test('does not count the bare Assets as a whole folder', () {
    // Arrange
    const source = '''
final a = Assets;
final b = Assets.flags.fr.toString();
final c = Assets
    .images
    .icons
    .settings;
final d = Other.icon;
''';

    // Act
    final result = unused(source: source);

    // Assert
    expect(
      result,
      unorderedEquals([
        'assets/icon.png',
        'assets/images/logo.png',
        'assets/images/icons/home.png',
        'assets/data/config.json',
        'assets/data/menu.json',
      ]),
    );
  });

  test('does not count what is in a comment', () {
    // Arrange
    const source = '// final a = Assets.images.logo;';

    // Act
    final result = unused(source: source);

    // Assert
    expect(result, contains('assets/images/logo.png'));
  });

  test('counts a path named in the pubspec', () {
    // Arrange
    const texts = {'assets/icon.png'};

    // Act
    final result = unused(source: '', texts: texts);

    // Assert
    expect(result, isNot(contains('assets/icon.png')));
  });

  test('counts one extension of a group, or the whole group', () {
    // Arrange
    final grouped = readAssetTree(
      project: appWith([
        'assets/brand/logo.png',
        'assets/brand/logo.svg',
        'assets/brand/mark.png',
        'assets/brand/mark.svg',
      ]),
      root: 'assets',
    );
    final usages = AssetUsages()
      ..addSource('''
final a = Assets.brand.logo.png;
final b = Assets.brand.mark;
''');

    // Act
    final result = usages.unusedIn(grouped).map((file) => file.path).toList();

    // Assert
    expect(result, ['assets/brand/logo.svg']);
  });
}
