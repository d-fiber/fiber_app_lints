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
import 'package:analyzer/dart/ast/token.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/view/view_name.dart';
import 'package:path/path.dart' as p;

/// The route that opens a view, as the folders of the view name it:
/// `features/tasks/add_task/add_task_view.dart` is
/// `context.navigator.tasks.addTask()`.
///
/// `fiber code unused` reads it to find the views no file opens, through
/// `context.navigator`, `replace`, `reset` or `AppLocations`.
///
/// ```dart
/// final route = ViewRoute.of(path: 'lib/src/features/tasks/add_task/add_task_view.dart', name: 'add_task');
/// route.members; // [tasks, addTask]
/// route.isOpenedIn('void open(BuildContext context) => context.navigator.tasks.addTask();'); // true
/// ```
final class ViewRoute {
  /// The members of `context.navigator` that open the view, in order.
  final List<String> members;

  const ViewRoute._(this.members);

  /// The route of the view [name] of the file at [path], from the package:
  /// `[tasks, addTask]` for `add_task` in `tasks/add_task/add_task_view.dart`,
  /// and `[settings]` for `settings` in `settings/settings_view.dart`, the
  /// main view of its folder.
  factory ViewRoute.of({required String path, required String name}) {
    final folders = p.posix
        .split(p.posix.dirname(p.posix.relative(path, from: FeatureFolder.features)))
        .where((folder) => folder != '.')
        .map(_camelCase)
        .toList();
    final member = ViewName(name).member;
    final isMain = folders.isNotEmpty && folders.last == member;
    return ViewRoute._(<String>[...folders, if (!isMain) member]);
  }

  /// The route as the code writes it: `context.navigator.tasks.addTask`.
  String get written => 'context.navigator.${members.join('.')}';

  /// Whether [code] opens the route, or reads its location: a route in a
  /// comment or in the text of a string is not a use.
  bool isOpenedIn(String code) {
    if (!code.contains(members.last)) return false;
    final opened = RegExp(
      r'\b(?:navigator(?: \. (?:replace|reset))?|AppLocations)'
      '${members.map((member) => ' \\. ${RegExp.escape(member)}').join()}'
      r'(?![\w$])',
    );
    return opened.hasMatch(_tokensOf(code));
  }

  /// The tokens of [code] joined by a space, its comments left out and
  /// each string written `''`: `context.navigator.tasks()` is
  /// `context . navigator . tasks ( )`.
  static String _tokensOf(String code) {
    final unit = parseString(content: code, throwIfDiagnostics: false).unit;
    final lexemes = <String>[];
    for (var token = unit.beginToken; !token.isEof; token = token.next ?? unit.endToken) {
      lexemes.add(token.type == TokenType.STRING ? "''" : token.lexeme);
    }
    return lexemes.join(' ');
  }

  static String _camelCase(String folder) {
    final words = folder.split('_').where((word) => word.isNotEmpty).toList();
    return <String>[
      if (words.isNotEmpty) words.first,
      for (final word in words.skip(1)) '${word[0].toUpperCase()}${word.substring(1)}',
    ].join();
  }
}
