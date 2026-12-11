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
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/code/code_names.dart';

/// What the generated widgets of an app, in `lib/gen/widgets/`, declare and
/// read: the named constructors of each widget, such as `Gap.medium`, and
/// the chains they read from the theme, such as `Theme.colors.action.link`.
///
/// `fiber build` writes them from the theme, one constructor for each
/// style of the fonts and each space, so the rules compare them with the
/// theme to tell when they are stale, and the quick fixes write only a
/// constructor that exists. The files are read again only when one of them
/// changes.
///
/// ```dart
/// final widgets = GeneratedWidgets.of(package);
/// widgets.constructorsOf('Gap'); // [none, tiny, small, ...]
/// widgets.readsFrom('Theme'); // [[spacing, none], ..., [colors, action, link]]
/// ```
final class GeneratedWidgets {
  /// The folder of the generated widgets, from the package.
  static const String folder = 'lib/gen/widgets';

  /// Whether the folder holds at least one generated file.
  final bool isExisting;

  final Map<String, List<String>> _constructors;
  final Map<String, List<List<String>>> _reads;

  const GeneratedWidgets._({
    required this.isExisting,
    required Map<String, List<String>> constructors,
    required Map<String, List<List<String>>> reads,
  }) : _constructors = constructors,
       _reads = reads;

  static final Map<String, _Cached> _cache = <String, _Cached>{};

  /// The generated widgets of [package], read once for each state of their
  /// files.
  factory GeneratedWidgets.of(Folder package) {
    final context = package.provider.pathContext;
    final root = package.provider.getFolder(context.joinAll(<String>[package.path, ...folder.split('/')]));
    final files = root.exists ? _generatedFilesOf(root) : const <File>[];
    final stamps = <String>[for (final file in files) '${file.path}@${_stampOf(file)}'];
    final key = '${identityHashCode(package.provider)}:${package.path}';
    final cached = _cache[key];
    if (cached != null && _same(cached.stamps, stamps)) return cached.widgets;
    final constructors = <String, List<String>>{};
    final reads = <String, List<List<String>>>{};
    for (final file in files) {
      final code = CodeNames.read(file);
      if (code != null) _read(code: code, constructors: constructors, reads: reads);
    }
    final widgets = GeneratedWidgets._(isExisting: files.isNotEmpty, constructors: constructors, reads: reads);
    _cache[key] = _Cached(stamps: stamps, widgets: widgets);
    return widgets;
  }

  /// Whether a generated file declares the class [widget].
  bool declares(String widget) => _constructors.containsKey(widget);

  /// The named constructors of the generated class [widget], such as the
  /// `medium` of `Gap.medium`, none when it is not generated.
  List<String> constructorsOf(String widget) => _constructors[widget] ?? const <String>[];

  /// The chains the generated widgets read from [owner], each without
  /// [owner] itself: `[colors, action, link]` for
  /// `Theme.colors.action.link`.
  List<List<String>> readsFrom(String owner) => _reads[owner] ?? const <List<String>>[];

  static void _read({
    required String code,
    required Map<String, List<String>> constructors,
    required Map<String, List<List<String>>> reads,
  }) {
    final unit = parseString(content: code, throwIfDiagnostics: false).unit;
    for (final declaration in unit.declarations.whereType<ClassDeclaration>()) {
      final names = constructors.putIfAbsent(declaration.namePart.typeName.lexeme, () => <String>[]);
      for (final constructor in declaration.body.members.whereType<ConstructorDeclaration>()) {
        final name = constructor.name;
        if (name != null && !names.contains(name.lexeme)) names.add(name.lexeme);
      }
    }
    for (var token = unit.beginToken; !token.isEof; token = token.next ?? unit.endToken) {
      final previous = token.previous;
      if (!token.isIdentifier || (previous != null && previous.type == TokenType.PERIOD)) continue;
      final chain = <String>[];
      var next = token.next;
      while (next != null && next.type == TokenType.PERIOD && (next.next?.isIdentifier ?? false)) {
        final name = next.next;
        if (name == null) break;
        chain.add(name.lexeme);
        next = name.next;
      }
      if (chain.isNotEmpty) reads.putIfAbsent(token.lexeme, () => <List<String>>[]).add(chain);
    }
  }

  static List<File> _generatedFilesOf(Folder folder) {
    final files = <File>[];
    for (final child in folder.getChildren()) {
      if (child is Folder) {
        files.addAll(_generatedFilesOf(child));
      } else if (child is File && child.path.endsWith('.g.dart')) {
        files.add(child);
      }
    }
    return files;
  }

  static int _stampOf(File file) {
    try {
      return file.modificationStamp;
    } on FileSystemException {
      return -1;
    }
  }

  static bool _same(List<String> first, List<String> second) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) return false;
    }
    return true;
  }
}

/// The generated widgets of a package, and the state of the files they
/// were read from.
final class _Cached {
  final List<String> stamps;
  final GeneratedWidgets widgets;

  const _Cached({required this.stamps, required this.widgets});
}
