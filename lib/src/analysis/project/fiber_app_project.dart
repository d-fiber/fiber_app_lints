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

/// What the package being analyzed says of itself in its `pubspec.yaml`:
/// whether it is the app of a Fiber project, which lists `fiber_app`
/// under `dependencies`, and the family of devices it is made for, which
/// `fiber create` writes under `fiber: family:`.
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
///
/// fiber:
///   family: mobile
/// ```
final class FiberAppProject {
  /// The answer for each `pubspec.yaml` read, by its path, with the stamp
  /// of the file when it was read and the file system it was read from, so
  /// an edited pubspec is read again.
  static final Map<String, _Answer> _answers = <String, _Answer>{};

  const FiberAppProject._();

  /// Whether the package of the file [context] analyzes depends on
  /// `fiber_app`. A file outside a package, or a package without a
  /// readable `pubspec.yaml`, is not an app.
  static bool isApp(RuleContext context) => _answerOf(context)?.isApp ?? false;

  /// The family of devices the package of the file [context] analyzes is
  /// made for, such as `mobile`, or null when its `pubspec.yaml` names
  /// none.
  static String? familyOf(RuleContext context) => _answerOf(context)?.family;

  /// The family of devices the package in [root] is made for, such as
  /// `mobile`, or null when its `pubspec.yaml` names none or is missing.
  ///
  /// A quick fix, which has a file and no [RuleContext], reads it so:
  ///
  /// ```dart
  /// final package = FeatureFolder.packageOf(resourceProvider.getFile(file));
  /// final family = package == null ? null : FiberAppProject.familyOfPackage(package);
  /// ```
  static String? familyOfPackage(Folder root) => _answerOfPackage(root)?.family;

  static _Answer? _answerOf(RuleContext context) {
    final root = context.package?.root;
    return root == null ? null : _answerOfPackage(root);
  }

  static _Answer? _answerOfPackage(Folder root) {
    final pubspec = root.getFile('pubspec.yaml');
    if (!pubspec.exists) return null;
    final stamp = pubspec.modificationStamp;
    final known = _answers[pubspec.path];
    if (known != null && known.stamp == stamp && identical(known.files, pubspec.provider)) return known;
    return _answers[pubspec.path] = _read(pubspec: pubspec, stamp: stamp);
  }

  static _Answer _read({required File pubspec, required int stamp}) {
    try {
      final content = loadYaml(pubspec.readAsStringSync());
      if (content is! YamlMap) return _Answer(stamp: stamp, files: pubspec.provider, isApp: false, family: null);
      final dependencies = content['dependencies'];
      final fiber = content['fiber'];
      final family = fiber is YamlMap ? fiber['family'] : null;
      return _Answer(
        stamp: stamp,
        files: pubspec.provider,
        isApp: dependencies is YamlMap && dependencies.containsKey('fiber_app'),
        family: family is String ? family : null,
      );
    } on Exception {
      return _Answer(stamp: stamp, files: pubspec.provider, isApp: false, family: null);
    }
  }
}

/// What [FiberAppProject] found in one `pubspec.yaml`.
final class _Answer {
  final int stamp;
  final ResourceProvider files;
  final bool isApp;
  final String? family;

  const _Answer({required this.stamp, required this.files, required this.isApp, required this.family});
}
