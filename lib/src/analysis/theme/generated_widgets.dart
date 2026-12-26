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

/// What the generated widgets of an app, in `lib/gen/widgets/`, declare:
/// the widgets, such as `Button`, and the named constructors of each, such
/// as `Gap.medium`.
///
/// fiber forge writes them from the design of the project, one file for
/// each widget, and a file written by hand there counts too. The rules
/// tell from them when the app has its own widget for a raw widget of
/// `fiber_app`, and the quick fixes write only a constructor that exists.
/// The files are read again only when one of them changes.
///
/// ```dart
/// final widgets = GeneratedWidgets.of(package);
/// widgets.declares('Button'); // true
/// widgets.constructorsOf('Gap'); // [none, tiny, small, ...]
/// ```
final class GeneratedWidgets {
  /// The folder of the generated widgets, from the package.
  static const String folder = 'lib/gen/widgets';
  final Map<String, List<String>> _constructors;
  static final Map<String, _Cached> _cache = <String, _Cached>{};

  const GeneratedWidgets._(this._constructors);

  /// The generated widgets of [package], read once for each state of their
  /// files.
  factory GeneratedWidgets.of(Folder package) {
    final context = package.provider.pathContext;
    final root = package.provider.getFolder(context.joinAll(<String>[package.path, ...folder.split('/')]));
    final files = root.exists ? _generatedFilesOf(root) : const <File>[];
    final stamps = files.map((file) => '${file.path}@${_stampOf(file)}').toList();
    final key = '${identityHashCode(package.provider)}:${package.path}';
    final cached = _cache[key];
    if (cached != null && _same(first: cached.stamps, second: stamps)) return cached.widgets;
    final constructors = <String, List<String>>{};
    for (final file in files) {
      final code = CodeNames.read(file);
      if (code != null) _read(code: code, constructors: constructors);
    }
    final widgets = GeneratedWidgets._(constructors);
    _cache[key] = _Cached(stamps: stamps, widgets: widgets);
    return widgets;
  }

  /// Whether a generated file declares the class [widget].
  bool declares(String widget) => _constructors.containsKey(widget);

  /// The named constructors of the generated class [widget], such as the
  /// `medium` of `Gap.medium`, none when it is not generated.
  List<String> constructorsOf(String widget) => _constructors[widget] ?? const <String>[];

  static void _read({required String code, required Map<String, List<String>> constructors}) {
    final unit = parseString(content: code, throwIfDiagnostics: false).unit;
    for (final declaration in unit.declarations.whereType<ClassDeclaration>()) {
      final names = constructors.putIfAbsent(declaration.namePart.typeName.lexeme, () => <String>[]);
      for (final constructor in declaration.body.members.whereType<ConstructorDeclaration>()) {
        final name = constructor.name;
        if (name != null && !names.contains(name.lexeme)) names.add(name.lexeme);
      }
    }
  }

  static List<File> _generatedFilesOf(Folder folder) {
    final files = <File>[];
    for (final child in folder.getChildren()) {
      if (child is Folder) {
        files.addAll(_generatedFilesOf(child));
      } else if (child is File && child.path.endsWith('.dart')) {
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

  static bool _same({required List<String> first, required List<String> second}) {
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
