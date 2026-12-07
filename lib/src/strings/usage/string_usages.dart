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

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:fiber_app_lints/src/strings/table/keys/group_name.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_key.dart';
import 'package:fiber_app_lints/src/strings/table/string_table.dart';
import 'package:fiber_app_lints/src/strings/usage/string_chain_visitor.dart';
import 'package:fiber_app_lints/src/strings/usage/string_usage.dart';
import 'package:path/path.dart' as p;

/// The strings the Dart code reaches, which `unused` and `clean` compare
/// with the CSV file.
///
/// Only code counts: a string named in a comment is not used.
///
/// `prefix.S.common.next`, through an import prefix, and
/// `S.languageOf(Language.fr).common.next` count like `S.common.next`.
/// `S.languageOf(...)` kept whole may read any string, so it uses them all.
///
/// ```dart
/// final usages = StringUsages()..addSource('final a = S.common.next;');
/// usages.unusedIn(table); // every key of the table but common.next
/// ```
final class StringUsages {
  /// Whether some code keeps `S.languageOf(...)` whole, which may read any
  /// string.
  bool _everyString = false;

  /// The groups some code reaches as a whole (`S.common`).
  final Set<GroupName> _wholeGroups = {};

  /// The strings some code reaches one by one (`S.common.next`).
  final Set<StringKey> _singleStrings = {};

  /// Adds the usages of the Dart [source].
  ///
  /// A source that does not compile yet still counts, so a file being
  /// edited does not make its strings look unused.
  void addSource(String source) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    unit.accept(
      StringChainVisitor(
        importPrefixes: {
          for (final directive in unit.directives)
            if (directive case ImportDirective(:final prefix?)) prefix.name,
        },
        onUsage: _record,
      ),
    );
  }

  /// Adds the Dart files of [folders] (`lib`, `test`) of the package at
  /// [project], the generated file [generated] aside, since it names every
  /// string. A folder that does not exist is skipped.
  Future<void> addFolders({
    required String project,
    required List<String> folders,
    required String generated,
  }) async {
    final skipped = p.normalize(p.join(project, generated));
    for (final folder in folders) {
      final directory = Directory(p.join(project, folder));
      if (!directory.existsSync()) continue;
      await for (final entity in directory.list(recursive: true)) {
        if (entity is File &&
            entity.path.endsWith('.dart') &&
            p.normalize(entity.path) != skipped) {
          addSource(await entity.readAsString());
        }
      }
    }
  }

  /// The keys of the strings of [table] nothing uses, in the order of the
  /// table.
  ///
  /// A string is used when the code reaches it (`S.common.next`), or reaches
  /// its whole group (`S.common` given to a function).
  List<StringKey> unusedIn(StringTable table) => [
    if (!_everyString)
      for (final group in table.groups)
        if (!_wholeGroups.contains(group.name))
          for (final string in group.strings)
            if (StringKey(group: group.name, id: string.id) case final key
                when !_singleStrings.contains(key))
              key,
  ];

  void _record(StringUsage usage) {
    switch (usage) {
      case EveryStringUsage():
        _everyString = true;
      case WholeGroupUsage(:final group):
        _wholeGroups.add(group);
      case SingleStringUsage(:final key):
        _singleStrings.add(key);
    }
  }
}
