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

import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:yaml/yaml.dart';

/// Whether the package being analyzed is the app of a Fiber project: its
/// `pubspec.yaml` lists `fiber_app` under `dependencies`.
///
/// The plugin runs wherever `analysis_options.yaml` turns it on, also in a
/// package that uses provider without being an app. The rules about
/// screens, texts and features only make sense in an app, so they ask this
/// first, and such a package only gets the rules about provider:
///
/// ```yaml
/// dependencies:
///   fiber_app:
///     path: ../../fiber_app
/// ```
final class FiberAppProject {
  /// The answer for each `pubspec.yaml` read, by its path, with the stamp
  /// of the file when it was read, so an edited pubspec is read again.
  static final Map<String, _Answer> _answers = <String, _Answer>{};

  const FiberAppProject._();

  /// Whether the package of the file [context] analyzes depends on
  /// `fiber_app`. A file outside a package, or a package without a
  /// readable `pubspec.yaml`, is not an app.
  static bool isApp(RuleContext context) {
    final root = context.package?.root;
    if (root == null) return false;
    final pubspec = root.getFile('pubspec.yaml');
    if (!pubspec.exists) return false;
    final stamp = pubspec.modificationStamp;
    final known = _answers[pubspec.path];
    if (known != null && known.stamp == stamp) return known.isApp;
    final isApp = _dependsOnFiberApp(pubspec);
    _answers[pubspec.path] = _Answer(stamp: stamp, isApp: isApp);
    return isApp;
  }

  static bool _dependsOnFiberApp(File pubspec) {
    try {
      final content = loadYaml(pubspec.readAsStringSync());
      if (content is! YamlMap) return false;
      final dependencies = content['dependencies'];
      return dependencies is YamlMap && dependencies.containsKey('fiber_app');
    } on Exception {
      return false;
    }
  }
}

/// What [FiberAppProject] found in one `pubspec.yaml`.
final class _Answer {
  final int stamp;
  final bool isApp;

  const _Answer({required this.stamp, required this.isApp});
}
