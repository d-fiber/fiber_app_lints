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
  test('a dry run wins over --yes', () {
    // Arrange
    const arguments = ['--dry-run', '--yes'];

    // Act
    final options = AssetOptions.parse(arguments);

    // Assert
    expect(options.cleanMode, CleanMode.dryRun);
  });

  test('--yes deletes without asking, and asking is the default', () {
    // Arrange
    const confirmed = ['--yes'];
    const plain = <String>[];

    // Act
    final modes = [AssetOptions.parse(confirmed).cleanMode, AssetOptions.parse(plain).cleanMode];

    // Assert
    expect(modes, [CleanMode.confirmed, CleanMode.ask]);
  });

  test('reads every option, the folder and the file normalized', () {
    // Arrange
    const arguments = [
      '--root',
      './resources/',
      '--output',
      'lib//gen/assets.g.dart',
      '--import',
      'package:fiber_app/fiber_app.dart',
      '--include-test',
      '--fail',
    ];

    // Act
    final options = AssetOptions.parse(arguments);

    // Assert
    expect(options.root, 'resources');
    expect(options.output, 'lib/gen/assets.g.dart');
    expect(options.runtimeImport, 'package:fiber_app/fiber_app.dart');
    expect(options.isIncludingTests, isTrue);
    expect(options.isFailingOnUnused, isTrue);
    expect(options.codeFolders, ['lib', 'test', 'integration_test']);
  });

  test('without options, reads the assets folder and the code of lib', () {
    // Arrange
    const arguments = <String>[];

    // Act
    final options = AssetOptions.parse(arguments);

    // Assert
    expect(options.root, AssetOptions.defaultRoot);
    expect(options.output, AssetOptions.defaultOutput);
    expect(options.runtimeImport, isNull);
    expect(options.isIncludingTests, isFalse);
    expect(options.isFailingOnUnused, isFalse);
    expect(options.codeFolders, ['lib']);
  });

  test('refuses an unknown option, a missing value or an import that is not a library', () {
    // Arrange
    const arguments = {
      '--verbose': 'Unknown option: --verbose.',
      '--root': '--root needs a value.',
      '--import lib/a.dart':
          '--import takes the package: URI of a Dart library, such as package:fiber_app/fiber_app.dart, '
          'not lib/a.dart.',
      '--import package:a':
          '--import takes the package: URI of a Dart library, such as '
          'package:fiber_app/fiber_app.dart, not package:a.',
    };

    // Act
    final messages = {
      for (final line in arguments.keys)
        line: () {
          try {
            AssetOptions.parse(line.split(' '));
            return null;
          } on FormatException catch (error) {
            return error.message;
          }
        }(),
    };

    // Assert
    expect(messages, arguments);
  });
}
