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

import 'dart:io';

import 'package:fiber_app_lints/assets.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../../support/assets/fixtures.dart';
import '../../../support/assets/temporary_app.dart';

/// Writes [bytes] in the file [path] of [app].
void _write({required String app, required String path, required List<int> bytes}) =>
    File(p.join(app, path)).writeAsBytesSync(bytes);

/// Writes [text] in the file [path] of [app].
void _writeText({required String app, required String path, required String text}) =>
    File(p.join(app, path)).writeAsStringSync(text);

void main() {
  test('gathers the font files of a folder into one family per name', () {
    // Arrange
    final app = appWith([
      'assets/fonts/Poppins-Regular.ttf',
      'assets/fonts/Poppins-Bold.ttf',
      'assets/fonts/Poppins-SemiBoldItalic.ttf',
    ]);
    for (final name in ['Poppins-Regular.ttf', 'Poppins-Bold.ttf', 'Poppins-SemiBoldItalic.ttf']) {
      _write(app: app, path: 'assets/fonts/$name', bytes: fixtureBytes('fonts/$name'));
    }

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    final family = root.folders.single.fontFamilies.single;
    expect(family.family, 'Poppins');
    expect(family.name, 'poppins');
    expect(family.chain, 'Assets.fonts.poppins');
    expect(family.files.map((file) => file.face).toList(), [
      const FontFace(family: 'Poppins', weight: 700),
      const FontFace(family: 'Poppins'),
      const FontFace(family: 'Poppins', weight: 600, isItalic: true),
    ]);
    expect(family.files.map((file) => file.kind), everyElement(AssetKind.font));
    expect(root.allFiles.map((file) => file.path), [
      'assets/fonts/Poppins-Bold.ttf',
      'assets/fonts/Poppins-Regular.ttf',
      'assets/fonts/Poppins-SemiBoldItalic.ttf',
    ]);
  });

  test('keeps the family the pubspec declares for a font file', () {
    // Arrange
    final app = appWith(['pubspec.yaml', 'assets/fonts/Poppins-Bold.ttf']);
    _write(app: app, path: 'assets/fonts/Poppins-Bold.ttf', bytes: fixtureBytes('fonts/Poppins-Bold.ttf'));
    _writeText(
      app: app,
      path: 'pubspec.yaml',
      text:
          'name: app\nflutter:\n  fonts:\n    - family: Brand\n      fonts:\n'
          '        - asset: assets/fonts/Poppins-Bold.ttf\n',
    );

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    final family = root.folders.single.fontFamilies.single;
    expect(family.family, 'Brand');
    expect(family.chain, 'Assets.fonts.brand');
    expect(family.files.single.face, const FontFace(family: 'Brand', weight: 700));
    expect(root.folders.single.members, [family]);
  });

  test('reads a JSON file mapped to a model with the shape of its content', () {
    // Arrange
    final app = appWith(['pubspec.yaml', 'assets/data/shop.json', 'assets/data/products.json']);
    _writeText(app: app, path: 'assets/data/shop.json', text: '﻿{"name": "shop"}');
    _writeText(app: app, path: 'assets/data/products.json', text: '[{"id": 1}]');
    _writeText(
      app: app,
      path: 'pubspec.yaml',
      text:
          'name: app\nfiber_app:\n  assets:\n    json:\n'
          '      assets/data/shop.json:\n        model: Shop\n        import: package:app/shop.dart\n'
          '      assets/data/products.json:\n        model: Product\n        import: package:app/product.dart\n',
    );

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    final files = root.allFiles.whereType<AssetJsonModelFile>().toList();
    expect(files.map((file) => '${file.path} ${file.model.model} ${file.shape.name}').toList(), [
      'assets/data/products.json Product list',
      'assets/data/shop.json Shop object',
    ]);
    expect(files.map((file) => file.kind), everyElement(AssetKind.jsonModel));
  });

  test('refuses a JSON file mapped to a model that is not valid JSON', () {
    // Arrange
    final app = appWith(['pubspec.yaml', 'assets/shop.json']);
    _writeText(app: app, path: 'assets/shop.json', text: '{"name":');
    _writeText(
      app: app,
      path: 'pubspec.yaml',
      text:
          'name: app\nfiber_app:\n  assets:\n    json:\n'
          '      assets/shop.json:\n        model: Shop\n        import: package:app/shop.dart\n',
    );

    // Act
    AssetFolder read() => readAssetTree(project: app, root: 'assets');

    // Assert
    expect(
      read,
      throwsA(
        isA<InvalidJsonModelAsset>()
            .having((error) => error.path, 'path', 'assets/shop.json')
            .having((error) => error.problem, 'problem', startsWith('is not valid JSON (')),
      ),
    );
  });

  test('refuses a JSON file mapped to a model that holds neither an object nor an array', () {
    // Arrange
    final app = appWith(['pubspec.yaml', 'assets/shop.json']);
    _writeText(app: app, path: 'assets/shop.json', text: '42');
    _writeText(
      app: app,
      path: 'pubspec.yaml',
      text:
          'name: app\nfiber_app:\n  assets:\n    json:\n'
          '      assets/shop.json:\n        model: Shop\n        import: package:app/shop.dart\n',
    );

    // Act
    AssetFolder read() => readAssetTree(project: app, root: 'assets');

    // Assert
    expect(
      read,
      throwsA(
        isA<InvalidJsonModelAsset>().having(
          (error) => error.problem,
          'problem',
          'holds neither an object nor an array',
        ),
      ),
    );
  });

  test('refuses a JSON file mapped to a model the assets folder lacks', () {
    // Arrange
    final app = appWith(['pubspec.yaml', 'assets/logo.png']);
    _writeText(
      app: app,
      path: 'pubspec.yaml',
      text:
          'name: app\nfiber_app:\n  assets:\n    json:\n'
          '      assets/shop.json:\n        model: Shop\n        import: package:app/shop.dart\n',
    );

    // Act
    AssetFolder read() => readAssetTree(project: app, root: 'assets');

    // Assert
    expect(read, throwsA(isA<MissingJsonModelAsset>().having((error) => error.path, 'path', 'assets/shop.json')));
  });

  test('tells a Lottie animation from its content', () {
    // Arrange
    final app = appWith(['assets/dot.json', 'assets/data.json']);
    _write(app: app, path: 'assets/dot.json', bytes: fixtureBytes('lottie/dot.json'));
    _writeText(app: app, path: 'assets/data.json', text: '[{"id": 1}]');

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    expect(
      {for (final file in root.loneFiles) file.name: file.kind},
      {'data': AssetKind.json, 'dot': AssetKind.lottie},
    );
  });

  test('refuses a Dart file or a pubspec in the assets folder', () {
    // Arrange
    final apps = [
      appWith(['assets/images/main.dart']),
      appWith(['assets/pubspec.yaml']),
    ];

    // Act
    final reads = apps
        .map(
          (app) =>
              () => readAssetTree(project: app, root: 'assets'),
        )
        .toList();

    // Assert
    expect(
      reads.first,
      throwsA(isA<AssetsRootHoldsCode>().having((error) => error.file, 'file', 'assets/images/main.dart')),
    );
    expect(
      reads.last,
      throwsA(isA<AssetsRootHoldsCode>().having((error) => error.file, 'file', 'assets/pubspec.yaml')),
    );
  });

  test('refuses a link to a folder that holds it', () {
    // Arrange
    final app = appWith(['assets/images/logo.png']);
    Link(p.join(app, 'assets', 'images', 'loop')).createSync(p.join(app, 'assets'));

    // Act
    AssetFolder read() => readAssetTree(project: app, root: 'assets');

    // Assert
    expect(read, throwsA(isA<AssetSymlinkLoop>().having((error) => error.link, 'link', 'assets/images/loop')));
  });

  test('marks the files under a link to a folder', () {
    // Arrange
    final app = appWith(['shared/logo.png', 'assets/icon.png']);
    Link(p.join(app, 'assets', 'shared')).createSync(p.join(app, 'shared'));

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    expect(
      {for (final file in root.allFiles) file.path: file.isBehindLink},
      {'assets/icon.png': false, 'assets/shared/logo.png': true},
    );
  });

  test('refuses an assets folder that is missing', () {
    // Arrange
    final app = appWith(['lib/main.dart']);

    // Act
    AssetFolder read() => readAssetTree(project: app, root: 'assets');

    // Assert
    expect(read, throwsA(isA<AssetsRootNotFound>().having((error) => error.root, 'root', 'assets')));
  });
}
