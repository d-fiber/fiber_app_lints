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

import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('feature_folder_test');
  });

  tearDown(() {
    root.deleteSync(recursive: true);
  });

  test('a link back to a parent folder is read once', () {
    // Arrange
    final features = p.join(root.path, 'lib', 'src', 'features');
    final tasks = Directory(p.join(features, 'tasks', 'add_task'))
      ..createSync(recursive: true);
    File(p.join(tasks.path, 'add_task_view.dart')).writeAsStringSync('');
    Link(p.join(tasks.path, 'loop')).createSync(features);
    final folder = PhysicalResourceProvider.INSTANCE.getFolder(features);

    // Act
    final nested = FeatureFolder.nestedFeaturesOf(folder);

    // Assert
    expect(nested.map((found) => found.shortName), <String>['add_task']);
  });

  test('a folder that cannot be read has no children', () {
    // Arrange
    final folder = PhysicalResourceProvider.INSTANCE.getFolder(
      p.join(root.path, 'missing'),
    );

    // Act
    final children = FeatureFolder.childrenOf(folder);

    // Assert
    expect(children, isEmpty);
  });
}
