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

import 'package:fiber_app_lints/src/analysis/view/view_file.dart';
import 'package:test/test.dart';

void main() {
  test('a file of a widgets folder of a feature is a widget', () {
    // Act
    final widget = ViewFile.isWidget(
      '/shop/lib/src/features/tasks/widgets/task_tile.dart',
    );

    // Assert
    expect(widget, isTrue);
  });

  test('a widgets folder above lib makes no file a widget', () {
    // Act
    final widget = ViewFile.isWidget(
      '/home/widgets/shop/lib/src/features/tasks/tasks_view.dart',
    );

    // Assert
    expect(widget, isFalse);
  });

  test('a file outside lib is not a widget', () {
    // Act
    final widget = ViewFile.isWidget('/shop/test/widgets/task_tile_test.dart');

    // Assert
    expect(widget, isFalse);
  });

  test('a file of a widgets folder is never a view', () {
    // Act
    final view = ViewFile.isView(
      '/shop/lib/src/features/tasks/widgets/task_list_view.dart',
    );
    final name = ViewFile.viewNameOf(
      '/shop/lib/src/features/tasks/widgets/task_list_view.dart',
    );

    // Assert
    expect(view, isFalse);
    expect(name, isNull);
  });

  test('a file that ends with _view.dart outside widgets is a view', () {
    // Act
    final view = ViewFile.isView(
      '/shop/lib/src/features/tasks/tasks_view.dart',
    );

    // Assert
    expect(view, isTrue);
  });
}
