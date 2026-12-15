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
  test('a naming problem ends the command with 65', () {
    // Arrange
    const exceptions = <AssetsException>[
      AssetNameConflict(chain: 'Assets.logo', folder: 'assets/logo', files: []),
      AssetNameCollision(chain: 'Assets.logo', paths: []),
    ];

    // Act
    final exits = exceptions.map((exception) => exception.exit);

    // Assert
    expect(exits, everyElement(CommandExit.nameConflict));
    expect(CommandExit.nameConflict.code, 65);
  });

  test('a missing or unreadable input ends the command with 66', () {
    // Arrange
    const exceptions = <AssetsException>[
      AssetsRootNotFound(root: 'assets', project: '.'),
      PubspecNotFound(project: '.', parent: null),
      UnreadableSource('lib/main.dart'),
    ];

    // Act
    final exits = exceptions.map((exception) => exception.exit);

    // Assert
    expect(exits, everyElement(CommandExit.noInput));
    expect(CommandExit.noInput.code, 66);
  });

  test('a file that cannot be written ends the command with 73', () {
    // Arrange
    const exception = WriteFailure(path: 'pubspec.yaml', reason: 'Denied');

    // Act
    final exit = exception.exit;

    // Assert
    expect(exit, CommandExit.cannotWrite);
    expect(exit.code, 73);
  });

  test('a project unsafe to change ends the command with 78', () {
    // Arrange
    const exceptions = <AssetsException>[
      AssetSymlinkLoop('assets/loop'),
      AssetsRootOutsideProject('..'),
      AssetsRootHoldsCode(root: 'assets', file: 'assets/a.dart'),
      InvalidPubspec('is broken'),
      FolderDeclaredAsFile('assets/images'),
      InvalidOutput('lib/a.txt'),
      ForeignOutput('lib/main.dart'),
    ];

    // Act
    final exits = exceptions.map((exception) => exception.exit);

    // Assert
    expect(exits, everyElement(CommandExit.invalidProject));
    expect(CommandExit.invalidProject.code, 78);
  });

  test('the message of a missing pubspec names the root of the app', () {
    // Arrange
    const exception = PubspecNotFound(project: '/app/lib', parent: '/app');

    // Act
    final message = exception.message;

    // Assert
    expect(
      message,
      'No pubspec.yaml in /app/lib: run the command from the root of the '
      'app, /app.',
    );
  });

  test('the message of a missing pubspec without a parent asks for the root of the app', () {
    // Arrange
    const exception = PubspecNotFound(project: '/tmp', parent: null);

    // Act
    final message = exception.message;

    // Assert
    expect(message, 'No pubspec.yaml in /tmp: run the command from the root of the app.');
  });

  test('every message names the files at fault and how to solve it', () {
    // Arrange
    const messages = <AssetsException, String>{
      AssetNameConflict(chain: 'Assets.images.logo', folder: 'assets/images/logo', files: ['a.png', 'a.svg']):
          'The folder assets/images/logo/ and the files a.png, a.svg would all be Assets.images.logo: '
          'rename the folder or the files.',
      AssetNameCollision(chain: 'Assets.images.logoDark.png', paths: ['logo_dark.png', 'logo-dark.png']):
          'logo_dark.png and logo-dark.png would all be Assets.images.logoDark.png: rename one of them.',
      AssetsRootNotFound(root: 'assets', project: '/app'):
          'No assets folder assets/ in /app: create it, or give its place with --root.',
      UnreadableSource('lib/main.dart'): 'Cannot read lib/main.dart as UTF-8: save it as UTF-8, then run again.',
      AssetSymlinkLoop('assets/loop'): 'The link assets/loop/ points to a folder that holds it: remove the link.',
      AssetsRootOutsideProject('..'):
          '--root .. is not a folder inside the app: give the folder of the assets, relative to the app (assets).',
      AssetsRootHoldsCode(root: 'assets', file: 'assets/a.dart'):
          'assets/ holds assets/a.dart, which is code, not an asset: move it out, or give the folder of the '
          'assets with --root.',
      InvalidPubspec('is not valid YAML'): 'pubspec.yaml is not valid YAML: fix it, then run again.',
      FolderDeclaredAsFile('assets/images'):
          'pubspec.yaml declares the folder assets/images without a trailing /, so Flutter reads it as a file: '
          'write assets/images/.',
      MissingJsonModelAsset('assets/data.json'):
          'pubspec.yaml maps assets/data.json to a model under fiber_app: assets: json:, but the assets folder '
          'has no such file: fix the path or remove the mapping.',
      InvalidJsonModelAsset(path: 'assets/data.json', problem: 'is not valid JSON'):
          'assets/data.json is not valid JSON, so it cannot be read into its model: fix the file or remove its '
          'mapping under fiber_app: assets: json:.',
      ShaderDeclaredAsAsset(entry: 'assets/shaders/', shader: 'assets/shaders/blur.frag'):
          'pubspec.yaml declares assets/shaders/ under flutter: assets:, which holds the shader '
          'assets/shaders/blur.frag: Flutter refuses a shader there. Remove the line assets/shaders/ and run '
          'again: the shader goes under flutter: shaders:, and the other files of its folder are declared one '
          'by one.',
      InvalidOutput('lib/a.txt'):
          '--output lib/a.txt is not a .dart file inside the app and outside the assets folder: give one, such '
          'as lib/gen/app/assets.g.dart.',
      ForeignOutput('lib/main.dart'):
          'lib/main.dart was not written by the assets package: give another --output, or delete the file '
          'first.',
      WriteFailure(path: 'pubspec.yaml', reason: 'Permission denied'):
          'Cannot write pubspec.yaml (Permission denied): make it writable, then run again.',
    };

    // Act
    final actual = {for (final exception in messages.keys) exception: exception.message};

    // Assert
    expect(actual, messages);
  });

  test('a mapped JSON file that is missing or broken ends the command with 78', () {
    // Arrange
    const exceptions = <AssetsException>[
      MissingJsonModelAsset('assets/data.json'),
      InvalidJsonModelAsset(path: 'assets/data.json', problem: 'is not valid JSON'),
      ShaderDeclaredAsAsset(entry: 'assets/shaders/', shader: 'assets/shaders/blur.frag'),
    ];

    // Act
    final exits = exceptions.map((exception) => exception.exit);

    // Assert
    expect(exits, everyElement(CommandExit.invalidProject));
  });

  test('the text of an exception starts with its kind and holds its message', () {
    // Arrange
    const exception = AssetSymlinkLoop('assets/loop');

    // Act
    final text = exception.toString();

    // Assert
    expect(text, 'AssetsException: ${exception.message}');
  });
}
