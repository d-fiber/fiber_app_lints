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

/// A change to a file of the app that `fiber code clean` makes: an edit
/// of its text, or the deletion of the whole file.
///
/// ```dart
/// const CodeChange(path: '/app/lib/main.dart', offset: 120, length: 4, replacement: '_gap');
/// const CodeChange.deletion('/app/lib/src/features/tasks/widgets/task_badge.dart');
/// ```
final class CodeChange {
  /// The file changed, absolute.
  final String path;

  /// Where the edit starts in the text of the file.
  final int offset;

  /// How many characters the edit replaces.
  final int length;

  /// The text written in place of the [length] characters at [offset].
  final String replacement;

  /// Whether the whole file is deleted, rather than edited.
  final bool isDeletion;

  /// Replaces the [length] characters at [offset] of the file at [path]
  /// with [replacement].
  const CodeChange({required this.path, required this.offset, required this.length, required this.replacement})
    : isDeletion = false;

  /// Deletes the file at [path].
  const CodeChange.deletion(this.path) : offset = 0, length = 0, replacement = '', isDeletion = true;

  /// Makes [changes] on the disk. A file with a deletion is deleted, and
  /// its edits dropped. The edits of each other file are applied from its
  /// end, and an edit that overlaps one applied already is skipped, so the
  /// changes found on one reading of the app all land. A folder a
  /// deletion leaves empty, such as `widgets/`, is deleted too.
  static void apply(List<CodeChange> changes) {
    final paths = <String>[];
    for (final change in changes) {
      if (!paths.contains(change.path)) paths.add(change.path);
    }
    for (final path in paths) {
      final ofFile = <CodeChange>[
        for (final change in changes)
          if (change.path == path) change,
      ];
      final file = File(path);
      if (!file.existsSync()) continue;
      if (ofFile.any((change) => change.isDeletion)) {
        file.deleteSync();
        _deleteEmpty(file.parent);
        continue;
      }
      ofFile.sort((first, second) => second.offset.compareTo(first.offset));
      var content = file.readAsStringSync();
      var end = content.length;
      for (final change in ofFile) {
        if (change.offset + change.length > end) continue;
        content = content.replaceRange(change.offset, change.offset + change.length, change.replacement);
        end = change.offset;
      }
      file.writeAsStringSync(content);
    }
  }

  /// Deletes [folder] when it is empty, then its parents left empty, up to
  /// the `lib` or `test` folder of the app.
  static void _deleteEmpty(Directory folder) {
    for (var current = folder; ; current = current.parent) {
      final name = current.uri.pathSegments.where((segment) => segment.isNotEmpty).lastOrNull;
      if (name == null || name == 'lib' || name == 'test' || !current.existsSync()) return;
      if (current.listSync().isNotEmpty) return;
      current.deleteSync();
    }
  }
}
