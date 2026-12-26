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

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:fiber_app_lints/src/code/app_files.dart';
import 'package:fiber_app_lints/src/code/app_unit.dart';
import 'package:fiber_app_lints/src/code/unused_constants.dart';
import 'package:fiber_app_lints/src/code/unused_declaration.dart';
import 'package:fiber_app_lints/src/code/unused_finder.dart';
import 'package:fiber_app_lints/src/code/unused_provider_members.dart';
import 'package:fiber_app_lints/src/code/unused_providers.dart';
import 'package:fiber_app_lints/src/code/unused_routes.dart';
import 'package:fiber_app_lints/src/code/unused_widgets.dart';
import 'package:path/path.dart' as p;

/// The declarations of an app that nothing uses, found on the resolved
/// code of the whole app: the views no file opens, the providers no view
/// creates, the public members of a provider no view reads, the widgets of
/// `widgets/` no screen builds, and the public constants of the screens
/// that no code, or only their own file, reads.
///
/// `fiber code unused` lists them and `fiber code clean` removes those it
/// can remove safely. They are not lint rules: a rule runs again only on
/// the file that changed, so a widget built for the first time in a view
/// would stay reported on its own file in the editor.
///
/// A use is a name the analyzer resolves to the declaration, in another
/// file of `lib/`, and of `test/` too with `isTestIncluded`: a call, a type,
/// a tear-off. A name in a comment or in the text of a string is not a
/// use, and a file another one exports is used whole.
///
/// ```dart
/// final unused = await UnusedCode.find(package: '/path/to/app');
/// unused.first.listed; // lib/src/features/tasks/widgets/task_badge.dart:31 TaskBadge: a widget no screen builds
/// ```
final class UnusedCode {
  /// The root of the app, absolute.
  final String root;

  /// Whether the files of `test/` count as users.
  final bool isTestIncluded;

  const UnusedCode._({required this.root, required this.isTestIncluded});

  /// The declarations of the app at [package] nothing uses, read by the
  /// files of `lib/`, and of `test/` too with [isTestIncluded], in the order
  /// of their files and lines.
  static Future<List<UnusedDeclaration>> find({required String package, bool isTestIncluded = false}) =>
      UnusedCode._(root: p.normalize(p.absolute(package)), isTestIncluded: isTestIncluded)._find();

  Future<List<UnusedDeclaration>> _find() async {
    final collection = AnalysisContextCollection(includedPaths: <String>[root]);
    final context = collection.contextFor(root);
    final units = <AppUnit>[];
    for (final folder in <String>['lib', if (isTestIncluded) 'test']) {
      final directory = Directory(p.join(root, folder));
      if (!directory.existsSync()) continue;
      final paths = <String>[
        for (final entity in directory.listSync(recursive: true, followLinks: false))
          if (entity is File && entity.path.endsWith('.dart')) p.normalize(entity.path),
      ]..sort();
      for (final path in paths) {
        final result = await context.currentSession.getResolvedUnit(path);
        if (result is ResolvedUnitResult) units.add(AppUnit(result: result, root: root));
      }
    }
    await collection.dispose();
    final app = AppFiles(units: units, root: root);
    final finders = <UnusedFinder>[
      UnusedRoutes(app),
      UnusedProviders(app),
      UnusedProviderMembers(app),
      UnusedWidgets(app),
      UnusedConstants(app),
    ];
    final unused = <UnusedDeclaration>[
      for (final finder in finders)
        for (final unit in app.lib) ...finder.findIn(unit),
    ];
    return unused..sort((first, second) {
      final byPath = first.path.compareTo(second.path);
      return byPath != 0 ? byPath : first.line.compareTo(second.line);
    });
  }
}
