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

import 'package:fiber_app_lints/src/assets/command/base/command_exit.dart';

/// Why a command of assets stops before it changes anything it cannot
/// change safely.
///
/// The cases fall in four families, one per [exit] code: the assets cannot
/// be named ([AssetNamingException]), something the command reads is
/// missing or unreadable ([MissingInputException]), the project is not one
/// the command can change safely ([UnsafeProjectException]), or a file
/// cannot be written ([WriteFailure]).
///
/// Each case says what went wrong and how to solve it in [message], for
/// the terminal:
///
/// ```dart
/// on AssetsException catch (error) {
///   stderr.writeln(error.message);
///   exitCode = error.exit.code;
/// }
/// ```
sealed class AssetsException implements Exception {
  const AssetsException();

  /// What went wrong and how to solve it, in one or two sentences.
  String get message;

  /// How the command it stops ends.
  CommandExit get exit;

  @override
  String toString() => 'AssetsException: $message';
}

/// Thrown when the files and folders of the assets folder cannot all get a
/// getter of their own.
///
/// Renaming a file or a folder solves it; the command never guesses a name
/// in its place, so an existing getter never silently moves to another
/// file.
sealed class AssetNamingException extends AssetsException {
  const AssetNamingException();

  @override
  CommandExit get exit => CommandExit.nameConflict;
}

/// Thrown when a folder and a group of files of the same folder ask for
/// the same getter: `images/logo/` next to `images/logo.png` and
/// `images/logo.svg` would all be `Assets.images.logo`.
///
/// The generator stops rather than merging them, since a file of the
/// folder could then take the name of an extension (`logo/png.png`), and
/// each rename would silently move getters around.
final class AssetNameConflict extends AssetNamingException {
  /// The getter both ask for (`Assets.images.logo`).
  final String chain;

  /// The folder, from the root of the app (`assets/images/logo`).
  final String folder;

  /// The paths of the files that share the name of [folder].
  final List<String> files;

  /// Creates the conflict between the [folder] and the [files] that ask for
  /// the getter [chain].
  const AssetNameConflict({
    required this.chain,
    required this.folder,
    required this.files,
  });

  @override
  String get message =>
      'The folder $folder/ and the files ${files.join(', ')} would all be '
      '$chain: rename the folder or the files.';
}

/// Thrown when two files or folders of one folder ask for the same getter
/// once their names are turned into Dart: `logo_dark.png` and
/// `logo-dark.png` would both be `Assets.images.logoDark.png`, `Logo.png`
/// and `logo.png` would both be `Assets.images.logo`.
///
/// Numbering them (`png2`) would hang on the order of the names, so adding
/// a file could silently point an existing getter to another file.
final class AssetNameCollision extends AssetNamingException {
  /// The getter they all ask for (`Assets.images.logoDark.png`).
  final String chain;

  /// The files or folders (with a trailing `/`) that ask for it, from the
  /// root of the app.
  final List<String> paths;

  /// Creates the collision of [paths] on the getter [chain].
  const AssetNameCollision({required this.chain, required this.paths});

  @override
  String get message =>
      '${paths.join(' and ')} would all be $chain: rename one of them.';
}

/// Thrown when something the command reads is not there, or cannot be
/// read: the assets folder, the pubspec, or a Dart file of the app.
sealed class MissingInputException extends AssetsException {
  const MissingInputException();

  @override
  CommandExit get exit => CommandExit.noInput;
}

/// Thrown when the assets folder does not exist, or is a file.
final class AssetsRootNotFound extends MissingInputException {
  /// The assets folder given by `--root`.
  final String root;

  /// The folder of the app.
  final String project;

  /// Creates the error for the missing folder [root] in the app at
  /// [project].
  const AssetsRootNotFound({required this.root, required this.project});

  @override
  String get message =>
      'No assets folder $root/ in $project: create it, or give its place '
      'with --root.';
}

/// Thrown when a command that writes runs where there is no
/// `pubspec.yaml`, as from a sub-folder of the app.
final class PubspecNotFound extends MissingInputException {
  /// The folder the command ran in.
  final String project;

  /// The nearest parent folder of [project] that holds a `pubspec.yaml`.
  final String? parent;

  /// Creates the error for the folder [project], with the nearest parent
  /// folder that holds a pubspec, [parent], when there is one.
  const PubspecNotFound({required this.project, required this.parent});

  @override
  String get message => switch (parent) {
    final String parent =>
      'No pubspec.yaml in $project: run the command from the root of the '
          'app, $parent.',
    null =>
      'No pubspec.yaml in $project: run the command from the root of the '
          'app.',
  };
}

/// Thrown when a Dart file of the app cannot be read as UTF-8 text: what
/// it uses is unknown, so `unused` and `clean` cannot tell.
final class UnreadableSource extends MissingInputException {
  /// The file, from the root of the app.
  final String path;

  /// Creates the error for the file [path].
  const UnreadableSource(this.path);

  @override
  String get message =>
      'Cannot read $path as UTF-8: save it as UTF-8, then run again.';
}

/// Thrown when the project is not one the command can change safely:
/// changing it anyway could delete code or lose what the pubspec says.
sealed class UnsafeProjectException extends AssetsException {
  const UnsafeProjectException();

  @override
  CommandExit get exit => CommandExit.invalidProject;
}

/// Thrown when a symbolic link under the assets folder points to one of
/// the folders that hold it, which would make the tree endless.
final class AssetSymlinkLoop extends UnsafeProjectException {
  /// The link, from the root of the app (`assets/images/loop`).
  final String link;

  /// Creates the loop made by the link [link].
  const AssetSymlinkLoop(this.link);

  @override
  String get message =>
      'The link $link/ points to a folder that holds it: remove the link.';
}

/// Thrown when `--root` names the app itself, a folder outside it, or an
/// absolute path: the commands would then name, and `clean` delete, files
/// that are not assets.
final class AssetsRootOutsideProject extends UnsafeProjectException {
  /// The folder given by `--root`.
  final String root;

  /// Creates the error for the folder [root].
  const AssetsRootOutsideProject(this.root);

  @override
  String get message =>
      '--root $root is not a folder inside the app: give the folder of the '
      'assets, relative to the app (assets).';
}

/// Thrown when the assets folder holds a Dart file or a `pubspec.yaml`:
/// it is code, not assets, and `clean` could delete it.
final class AssetsRootHoldsCode extends UnsafeProjectException {
  /// The assets folder.
  final String root;

  /// The Dart file or pubspec found in it, from the root of the app.
  final String file;

  /// Creates the error for the [file] found under [root].
  const AssetsRootHoldsCode({required this.root, required this.file});

  @override
  String get message =>
      '$root/ holds $file, which is code, not an asset: move it out, or give '
      'the folder of the assets with --root.';
}

/// Thrown when `pubspec.yaml` cannot be read safely: it is not valid YAML,
/// or `flutter:`, `flutter: assets:` or `flutter: fonts:` does not have the
/// shape Flutter expects. Editing it could then lose what it says.
final class InvalidPubspec extends UnsafeProjectException {
  /// What is wrong, as the end of a sentence about `pubspec.yaml`.
  final String problem;

  /// Creates the error, [problem] telling what is wrong.
  const InvalidPubspec(this.problem);

  @override
  String get message => 'pubspec.yaml $problem: fix it, then run again.';
}

/// Thrown when `flutter: assets:` names a folder without its trailing `/`:
/// Flutter reads it as a file and the build fails.
final class FolderDeclaredAsFile extends UnsafeProjectException {
  /// The entry, as written in `pubspec.yaml` (`assets/images`).
  final String path;

  /// Creates the error for the entry [path].
  const FolderDeclaredAsFile(this.path);

  @override
  String get message =>
      'pubspec.yaml declares the folder $path without a trailing /, so '
      'Flutter reads it as a file: write $path/.';
}

/// Thrown when `pubspec.yaml` maps a JSON file to a model under
/// `fiber_app: assets: json:` and the assets folder has no such file: the model
/// would be read from nothing.
final class MissingJsonModelAsset extends UnsafeProjectException {
  /// The file the pubspec maps, from the root of the app.
  final String path;

  /// Creates the error for the mapped file [path].
  const MissingJsonModelAsset(this.path);

  @override
  String get message =>
      'pubspec.yaml maps $path to a model under fiber_app: assets: json:, but '
      'the assets folder has no such file: fix the path or remove the '
      'mapping.';
}

/// Thrown when a JSON file mapped to a model is not valid JSON, or holds
/// neither an object nor an array: no model can be read from it.
final class InvalidJsonModelAsset extends UnsafeProjectException {
  /// The file, from the root of the app.
  final String path;

  /// What is wrong, as the end of a sentence about the file.
  final String problem;

  /// Creates the error for the file [path], [problem] telling what is
  /// wrong.
  const InvalidJsonModelAsset({required this.path, required this.problem});

  @override
  String get message =>
      '$path $problem, so it cannot be read into its model: fix the file '
      'or remove its mapping under fiber_app: assets: json:.';
}

/// Thrown when `flutter: assets:` declares a shader, or a folder that
/// holds one: Flutter refuses a shader outside `flutter: shaders:`, where
/// the command declares it.
final class ShaderDeclaredAsAsset extends UnsafeProjectException {
  /// The entry of `flutter: assets:` (`assets/shaders/`).
  final String entry;

  /// The shader it declares, from the root of the app.
  final String shader;

  /// Creates the error for the [entry] that declares [shader].
  const ShaderDeclaredAsAsset({required this.entry, required this.shader});

  @override
  String get message =>
      'pubspec.yaml declares $entry under flutter: assets:, which holds the '
      'shader $shader: Flutter refuses a shader there. Remove the line '
      '$entry and run again: the shader goes under flutter: shaders:, and '
      'the other files of its folder are declared one by one.';
}

/// Thrown when `--output` is not a Dart file inside the app, outside the
/// assets folder.
final class InvalidOutput extends UnsafeProjectException {
  /// The file given by `--output`.
  final String output;

  /// Creates the error for the file [output].
  const InvalidOutput(this.output);

  @override
  String get message =>
      '--output $output is not a .dart file inside the app and outside the '
      'assets folder: give one, such as lib/gen/assets.g.dart.';
}

/// Thrown when the file of `--output` exists and was not written by
/// assets, so writing it would erase code.
final class ForeignOutput extends UnsafeProjectException {
  /// The file given by `--output`.
  final String output;

  /// Creates the error for the file [output].
  const ForeignOutput(this.output);

  @override
  String get message =>
      '$output was not written by the assets package: give another '
      '--output, or delete the file first.';
}

/// Thrown when a file cannot be written: it is read-only, or its folder
/// is.
final class WriteFailure extends AssetsException {
  /// The file, from the root of the app.
  final String path;

  /// What the system said (`Permission denied`).
  final String reason;

  /// Creates the error for the file [path], with the [reason] of the
  /// system.
  const WriteFailure({required this.path, required this.reason});

  @override
  String get message =>
      'Cannot write $path ($reason): make it writable, then run again.';

  @override
  CommandExit get exit => CommandExit.cannotWrite;
}
