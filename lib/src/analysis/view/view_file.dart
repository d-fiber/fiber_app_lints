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

import 'package:path/path.dart' as p;

/// The names a view file gives: `counter_view.dart` holds `CounterView`.
final class ViewFile {
  /// The end of the name of the file of a view.
  static const String suffix = '_view.dart';

  const ViewFile._();

  /// Whether the file at [path] is the file of a view.
  ///
  /// A file of a `widgets/` folder is a part of a screen, never a screen,
  /// even when its name ends with `_view.dart`, as
  /// `widgets/task_list_view.dart` for a `TaskListView` built on Flutter's
  /// `ListView`.
  static bool isView(String path) =>
      p.basename(path).endsWith(suffix) && !isWidget(path);

  /// Whether the file at [path] is in a `widgets/` folder of a feature,
  /// where the parts of a view live.
  ///
  /// Only the folders under `lib/` count, so a project kept in a folder
  /// named `widgets`, as `~/widgets/shop/lib/main.dart`, has no widget
  /// files for that.
  static bool isWidget(String path) {
    final folders = p.split(p.dirname(path));
    final lib = folders.lastIndexOf('lib');
    return lib >= 0 && folders.skip(lib + 1).contains('widgets');
  }

  /// Whether the file at [path] is a view or one of its widgets.
  static bool isViewOrWidget(String path) => isView(path) || isWidget(path);

  /// The name of the view of the file at [path], such as `CounterView` for
  /// `counter_view.dart`, or `null` when it is not the file of a view, such
  /// as a file of a `widgets/` folder.
  static String? viewNameOf(String path) {
    final name = p.basename(path);
    if (!isView(path)) return null;
    final words = name
        .substring(0, name.length - suffix.length)
        .split('_')
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}');
    return '${words.join()}View';
  }

  /// The file of a view named [name]: `counter_view.dart` for
  /// `CounterView`.
  static String fileNameOf(String name) {
    final base = name.replaceFirst(RegExp(r'View$'), '');
    final snake = base.replaceAllMapped(
      RegExp('(?<=[a-z0-9])([A-Z])'),
      (match) => '_${match[1]}',
    );
    return '${snake.toLowerCase()}$suffix';
  }
}
