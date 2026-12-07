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

import 'package:fiber_app_lints/src/assets/errors/assets_exception.dart';
import 'package:fiber_app_lints/src/assets/pubspec/reading/pubspec_file.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_member.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_path.dart';
import 'package:fiber_app_lints/src/assets/tree/reading/asset_settings.dart';
import 'package:fiber_app_lints/src/assets/tree/reading/folder_reader.dart';
import 'package:path/path.dart' as p;

/// The assets under [root] (`assets`), from the folder [project] of the
/// app, named as the generated code names them.
///
/// Hidden files (`.DS_Store`) and resolution variants are left out;
/// symbolic links are followed, as Flutter follows them. The pubspec of
/// the app, when there is one, tells the JSON files read into a model and
/// the family of the fonts declared by hand.
///
/// Throws an [AssetsRootNotFound] when [root] is not a folder, an
/// [AssetsRootHoldsCode] when it holds a Dart file or a pubspec, an
/// [AssetNameConflict] when a folder has the name of a group of files next
/// to it, an [AssetNameCollision] when two files or folders ask for the
/// same getter, an [AssetSymlinkLoop] when a link points to a folder that
/// holds it, an [InvalidPubspec] when its `fiber_app: assets:` settings are
/// malformed, and a [MissingJsonModelAsset] or an [InvalidJsonModelAsset]
/// when a JSON file mapped to a model is missing or is no object nor
/// array.
///
/// ```dart
/// final assets = readAssetTree(project: 'path/to/app', root: 'assets');
/// assets.allFiles.first.chain; // Assets.images.logo
/// ```
AssetFolder readAssetTree({required String project, required String root}) {
  final directory = Directory(p.join(project, root));
  if (!directory.existsSync()) {
    throw AssetsRootNotFound(root: root, project: project);
  }
  final pubspec = pubspecFileOf(project);
  final settings = pubspec.existsSync()
      ? AssetSettings.ofPubspec(pubspec.readAsStringSync())
      : AssetSettings.none;
  final tree = FolderReader.root(
    directory: directory,
    root: AssetPath(p.posix.normalize(root)),
    settings: settings,
  ).read();
  final paths = {for (final file in tree.allFiles) file.path};
  for (final model in settings.jsonModels) {
    if (!paths.contains(model.asset)) {
      throw MissingJsonModelAsset(model.asset);
    }
  }
  return tree;
}
