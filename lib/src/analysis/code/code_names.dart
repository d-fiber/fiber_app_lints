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

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/file_system/file_system.dart';

/// The names a piece of Dart code reads or declares, for the rules that
/// look for a class in the other files of `lib/`.
///
/// Comments and the text of strings are left out, so a name written in a
/// comment or a message is not a use; a name inside an interpolation is.
///
/// ```dart
/// CodeNames.of("// TaskTile\nfinal Widget tile = TaskTile();"); // {final, Widget, tile, TaskTile}
/// CodeNames.read(file); // its text, or null when it cannot be read
/// ```
final class CodeNames {
  const CodeNames._();

  /// The identifiers of [code], its comments and the text of its strings
  /// left out.
  static Set<String> of(String code) {
    final names = <String>{};
    final unit = parseString(content: code, throwIfDiagnostics: false).unit;
    for (var token = unit.beginToken; !token.isEof; token = token.next ?? unit.endToken) {
      if (token.isIdentifier) {
        names.add(token.lexeme);
      }
    }
    return names;
  }

  /// The offsets of the identifiers [name] of [code], those of its
  /// comments and of the text of its strings left out, for a quick fix
  /// that renames them.
  static List<int> offsetsOf({required String code, required String name}) {
    final offsets = <int>[];
    final unit = parseString(content: code, throwIfDiagnostics: false).unit;
    for (var token = unit.beginToken; !token.isEof; token = token.next ?? unit.endToken) {
      if (token.isIdentifier && token.lexeme == name) {
        offsets.add(token.offset);
      }
    }
    return offsets;
  }

  /// The text of [file], or `null` when it cannot be read.
  static String? read(File file) {
    try {
      return file.readAsStringSync();
    } on FileSystemException {
      return null;
    }
  }

  /// The folder `lib` that holds [folder], or [folder] itself when none
  /// does.
  static Folder libOf(Folder folder) {
    for (Folder? current = folder; current != null; current = current.parent) {
      if (current.shortName == 'lib') return current;
      if (current.isRoot) break;
    }
    return folder;
  }
}
