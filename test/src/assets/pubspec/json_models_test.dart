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
  test('reads the JSON files mapped to a model, in the order of the pubspec', () {
    // Arrange
    const yaml = '''
fiber_app:
  assets:
    json:
      assets/data/shop.json:
        model: Shop
        import: package:services/services.dart
      ./assets/data/products.json:
        model: Product
        import: package:shop/src/product.dart
''';

    // Act
    final models = jsonModelsOf(yaml);

    // Assert
    expect(
      [for (final model in models) '${model.asset} ${model.model} ${model.library}'],
      [
        'assets/data/shop.json Shop package:services/services.dart',
        'assets/data/products.json Product package:shop/src/product.dart',
      ],
    );
  });

  test('a pubspec without settings maps nothing', () {
    // Arrange
    const yaml = 'name: shop\n';

    // Act
    final models = jsonModelsOf(yaml);

    // Assert
    expect(models, isEmpty);
  });

  test('refuses a malformed mapping, saying what is wrong', () {
    // Arrange
    const yamls = {
      'fiber_app: true\n': 'that is not a map',
      'fiber_app:\n  assets: true\n': 'that is not a map',
      'fiber_app:\n  assets:\n    jsn: {}\n': 'jsn',
      'fiber_app:\n  assets:\n    json:\n      a.csv:\n        model: A\n        import: package:a/a.dart\n':
          'not the path of a .json file',
      'fiber_app:\n  assets:\n    json:\n      a.json:\n        model: A\n': 'without exactly a model: and an import:',
      'fiber_app:\n  assets:\n    json:\n      a.json:\n        model: a-b\n        import: package:a/a.dart\n':
          'not the name of a Dart class',
      'fiber_app:\n  assets:\n    json:\n      a.json:\n        model: A\n        import: lib/a.dart\n':
          'not the package: URI of a Dart library',
    };

    // Act
    final messages = {
      for (final yaml in yamls.keys)
        yaml: () {
          try {
            jsonModelsOf(yaml);
            return 'no error';
          } on InvalidPubspec catch (error) {
            return error.message;
          }
        }(),
    };

    // Assert
    for (final MapEntry(key: yaml, value: problem) in yamls.entries) {
      expect(messages[yaml], contains(problem), reason: yaml);
    }
  });
}
