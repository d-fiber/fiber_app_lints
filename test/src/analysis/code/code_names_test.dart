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

import 'package:analyzer/file_system/memory_file_system.dart';
import 'package:fiber_app_lints/src/analysis/code/code_names.dart';
import 'package:test/test.dart';

void main() {
  test('of gives the names of the code, but not those of its comments and strings', () {
    // Arrange
    const code = "// TaskTile\nfinal Widget tile = TaskTile(title: 'Header \$name');";

    // Act
    final names = CodeNames.of(code);

    // Assert
    expect(names, containsAll(['Widget', 'tile', 'TaskTile', 'title', 'name']));
    expect(names, isNot(contains('Header')));
  });

  test('offsetsOf gives where the name is written as code only', () {
    // Arrange
    const code = "// Tile\nfinal Tile tile = Tile('Tile');";

    // Act
    final offsets = CodeNames.offsetsOf(code: code, name: 'Tile');

    // Assert
    expect(offsets, [14, 26]);
  });

  test('read gives the text of a file, or null when it is missing', () {
    // Arrange
    final provider = MemoryResourceProvider();
    final present = provider.newFile('/app/lib/a.dart', 'class A {}');
    final missing = provider.getFile('/app/lib/b.dart');

    // Act
    final texts = [CodeNames.read(present), CodeNames.read(missing)];

    // Assert
    expect(texts, ['class A {}', null]);
  });

  test('libOf gives the lib folder that holds a folder, or the folder itself', () {
    // Arrange
    final provider = MemoryResourceProvider();
    final features = provider.newFolder('/app/lib/src/features');
    final tool = provider.newFolder('/app/tool');

    // Act
    final folders = [CodeNames.libOf(features), CodeNames.libOf(tool)];

    // Assert
    expect(folders.map((folder) => folder.path), ['/app/lib', '/app/tool']);
  });
}
