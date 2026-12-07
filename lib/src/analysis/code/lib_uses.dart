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
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/code/code_names.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';

/// What the other Dart files of `lib/` say about a file: whether one of
/// them exports it, and whether one of them names a declaration of it.
///
/// The rules that ask "is this used anywhere else?" read `lib/` once
/// through it, so a widget and a constant are judged the same way: a name
/// in the code of another file is a use, an `export` of the file is a use,
/// and a name in a comment, in the text of a string or in a test is not.
///
/// ```dart
/// final uses = LibUses.around(file: widgetFile, own: <String>{widgetFile.path});
/// if (!uses.isExported && !uses.names('TaskTile')) { ... } // unused
/// ```
final class LibUses {
  /// Whether another file of `lib/` exports the file.
  final bool isExported;
  final List<String> _codes;
  final Map<String, Set<String>> _names = <String, Set<String>>{};

  LibUses._({required this.isExported, required this._codes});

  /// Reads the Dart files of the `lib/` folder that holds [file], those of
  /// [own] left out, such as the parts of its library.
  factory LibUses.around({required File file, required Set<String> own}) {
    final lib = CodeNames.libOf(file.parent);
    final codes = <String>[];
    var isExported = false;
    for (final other in dartFilesOf(lib)) {
      final code = own.contains(other.path) ? null : CodeNames.read(other);
      if (code == null) continue;
      codes.add(code);
      if (!isExported &&
          exports(code: code, from: other, target: file, lib: lib)) {
        isExported = true;
      }
    }
    return LibUses._(isExported: isExported, codes: codes);
  }

  /// Whether the code of another file names [name], its comments and the
  /// text of its strings left out.
  bool names(String name) {
    final written = RegExp('\\b${RegExp.escape(name)}(?![\\w\$])');
    for (final code in _codes) {
      if (written.hasMatch(code) &&
          (_names[code] ??= CodeNames.of(code)).contains(name)) {
        return true;
      }
    }
    return false;
  }

  /// Whether [code], the text of the file [from], exports [target]: a
  /// relative URI is read from the folder of [from], a `package:` URI from
  /// [lib]. A file of the same name in another folder is another file.
  static bool exports({
    required String code,
    required File from,
    required File target,
    required Folder lib,
  }) {
    if (!code.contains(target.shortName)) return false;
    final context = target.provider.pathContext;
    final unit = parseString(content: code, throwIfDiagnostics: false).unit;
    return unit.directives.whereType<ExportDirective>().any((directive) {
      final uri = directive.uri.stringValue;
      if (uri == null || !uri.endsWith(target.shortName)) return false;
      final Uri parsed;
      try {
        parsed = Uri.parse(uri);
      } on FormatException {
        return false;
      }
      final String path;
      if (parsed.isScheme('package')) {
        final segments = parsed.pathSegments;
        if (segments.length < 2) return false;
        path = context.joinAll(<String>[lib.path, ...segments.skip(1)]);
      } else if (parsed.hasScheme) {
        return false;
      } else {
        path = context.join(
          from.parent.path,
          context.joinAll(parsed.pathSegments),
        );
      }
      return context.equals(context.normalize(path), target.path);
    });
  }

  /// The Dart files of [folder] and its folders. A folder reached twice
  /// through a link is read once.
  static List<File> dartFilesOf(Folder folder) {
    final files = <File>[];
    final seen = <String>{};
    void visit(Folder current) {
      if (!seen.add(FeatureFolder.realPathOf(current))) return;
      for (final child in FeatureFolder.childrenOf(current)) {
        if (child is Folder) {
          visit(child);
        } else if (child is File && child.path.endsWith('.dart')) {
          files.add(child);
        }
      }
    }

    visit(folder);
    return files;
  }
}
