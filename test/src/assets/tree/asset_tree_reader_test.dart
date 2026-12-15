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
  test('names folders and files, leaving out variants and hidden files', () {
    // Arrange
    final app = appWith([
      'assets/images/app_logo.png',
      'assets/images/2.0x/app_logo.png',
      'assets/images/icons/home.png',
      'assets/.DS_Store',
    ]);

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    expect(root.allFiles.map((file) => file.path), ['assets/images/app_logo.png', 'assets/images/icons/home.png']);
    final images = root.folders.single;
    expect(images.files.single.chain, 'Assets.images.appLogo');
    expect(images.folders.single.className, '_ImagesIcons');
  });

  test('groups the files that share a name under one getter', () {
    // Arrange
    final app = appWith([
      'assets/images/logo.png',
      'assets/images/logo.svg',
      'assets/images/2.0x/logo.png',
      'assets/images/icons/home.png',
    ]);

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    final images = root.folders.single;
    final logo = images.groups.single;
    expect(images.loneFiles, isEmpty);
    expect(logo.name, 'logo');
    expect(logo.chain, 'Assets.images.logo');
    expect(logo.className, '_ImagesLogo');
    expect(logo.files.map((file) => file.name), ['png', 'svg']);
    expect(logo.files.map((file) => file.chain), ['Assets.images.logo.png', 'Assets.images.logo.svg']);
    expect(images.folders.single.loneFiles.single.chain, 'Assets.images.icons.home');
    expect(root.allFiles.map((file) => file.path), [
      'assets/images/logo.png',
      'assets/images/logo.svg',
      'assets/images/icons/home.png',
    ]);
  });

  test('names each extension as a member, keywords and digits included', () {
    // Arrange
    final app = appWith([
      'assets/icon',
      'assets/icon.9patch',
      'assets/icon.JPEG',
      'assets/icon.class',
      'assets/icon.in',
    ]);

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    expect(root.groups.single.files.map((file) => file.name), [
      'asset',
      'asset9patch',
      'jpeg',
      'assetClass',
      'assetIn',
    ]);
  });

  test('takes the extension after the last dot only', () {
    // Arrange
    final app = appWith([
      'assets/archive.tar.gz',
      'assets/archive.zip',
      'assets/backup.tar.bz2',
      'assets/backup.tar.gz',
    ]);

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    expect(root.loneFiles.map((file) => file.name), ['archiveTar', 'archive']);
    expect(root.groups.single.name, 'backupTar');
    expect(root.groups.single.files.map((file) => file.name), ['bz2', 'gz']);
  });

  test('stops when a folder has the name of a group next to it', () {
    // Arrange
    final app = appWith(['assets/images/logo/mark.png', 'assets/images/logo.png', 'assets/images/logo.svg']);

    // Act
    AssetFolder read() => readAssetTree(project: app, root: 'assets');

    // Assert
    expect(
      read,
      throwsA(
        isA<AssetNameConflict>().having(
          (conflict) => conflict.message,
          'message',
          'The folder assets/images/logo/ and the files '
              'assets/images/logo.png, assets/images/logo.svg would all be '
              'Assets.images.logo: rename the folder or the files.',
        ),
      ),
    );
  });

  test('keeps the extension of a lone file named like a folder', () {
    // Arrange
    final app = appWith(['assets/logo/mark.png', 'assets/logo.png']);

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    expect(root.loneFiles.single.chain, 'Assets.logoPng');
    expect(root.folders.single.chain, 'Assets.logo');
  });

  test('gives a number to a class name another folder already has', () {
    // Arrange
    final app = appWith(['assets/images/logo.png', 'assets/images/logo.svg', 'assets/images_logo/mark.png']);

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    final images = root.folders.firstWhere((folder) => folder.name == 'images');
    final imagesLogo = root.folders.firstWhere((folder) => folder.name == 'imagesLogo');
    expect(images.groups.single.className, '_ImagesLogo');
    expect(imagesLogo.className, '_ImagesLogo2');
  });

  test('gives a valid name to a file that starts with a digit', () {
    // Arrange
    final app = appWith(['assets/1x.json']);

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    expect(root.loneFiles.single.name, 'asset1x');
  });

  test('gives a valid name to a file with quotes or dollars in its name', () {
    // Arrange
    final app = appWith([r"assets/it's$.json"]);

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    expect(root.loneFiles.single.name, 'itS');
  });

  test('lists the files under a sub-folder of a variant folder apart', () {
    // Arrange
    final app = appWith([
      'assets/images/logo.png',
      'assets/images/2.0x/logo.png',
      'assets/images/2.0x/icons/home.png',
      'assets/images/2.0x/icons/.DS_Store',
      'assets/screens/2.0x/2.0x/home.png',
    ]);

    // Act
    final root = readAssetTree(project: app, root: 'assets');

    // Assert
    expect(root.allFiles.map((file) => file.path), ['assets/images/logo.png']);
    expect(root.allVariantSubfolderFiles, ['assets/screens/2.0x/2.0x/home.png', 'assets/images/2.0x/icons/home.png']);
    expect(root.allOrphanVariants, isEmpty);
  });
}
