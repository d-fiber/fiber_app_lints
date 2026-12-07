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

import 'dart:convert';
import 'dart:io';

import 'package:fiber_app_lints/src/assets/errors/assets_exception.dart';
import 'package:fiber_app_lints/src/assets/naming/identifiers/class_name.dart';
import 'package:fiber_app_lints/src/assets/naming/identifiers/member_name.dart';
import 'package:fiber_app_lints/src/assets/naming/registry/class_names.dart';
import 'package:fiber_app_lints/src/assets/naming/registry/member_names.dart';
import 'package:fiber_app_lints/src/assets/naming/words/word_case.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_chain.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_json_model.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_kind.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_member.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_path.dart';
import 'package:fiber_app_lints/src/assets/tree/model/font_face.dart';
import 'package:fiber_app_lints/src/assets/tree/reading/asset_settings.dart';
import 'package:fiber_app_lints/src/assets/tree/reading/folder_entries.dart';
import 'package:fiber_app_lints/src/assets/tree/reading/font_face_reader.dart';
import 'package:fiber_app_lints/src/assets/tree/reading/lottie_detection.dart';
import 'package:path/path.dart' as p;

/// A reader of one folder of assets into an [AssetFolder], named as the
/// generated code names it.
final class FolderReader {
  /// The folder on the disk.
  final Directory _directory;

  /// The assets folder, from the root of the app (`assets`).
  final AssetPath _root;

  /// This folder, from the root of the app (`assets/images`).
  final AssetPath _path;

  /// How the code reaches this folder: `Assets`, `Assets.images`.
  final AssetChain _chain;

  /// The getter of this folder in the class of its parent, empty for the
  /// root.
  final String _name;

  /// The name of the generated class of this folder.
  final String _className;

  /// The class names given so far in the generated file, shared by every
  /// reader of the tree.
  final ClassNames _classNames;

  /// The getters the class of this folder cannot have.
  final Set<String> _reservedNames;

  /// The real paths of this folder and of the folders that hold it, by
  /// which a symbolic link that loops is found.
  final Set<String> _ancestors;

  /// Whether a symbolic link to a folder leads to this one.
  final bool _isBehindLink;

  /// What the pubspec tells about the kind of some files.
  final AssetSettings _settings;

  /// Creates the reader of the assets folder [root], found at [directory]
  /// on the disk.
  ///
  /// The root folder is the class `Assets` itself, in which `all` is taken
  /// by the list of every asset, and `allImages` by the list of every
  /// image.
  ///
  /// [settings] tells the kind of the files the pubspec maps, such as a
  /// JSON read into a model.
  FolderReader.root({
    required Directory directory,
    required AssetPath root,
    AssetSettings settings = AssetSettings.none,
  }) : this._(
         directory: directory,
         root: root,
         path: root,
         chain: AssetChain.root,
         name: '',
         className: 'Assets',
         classNames: ClassNames(),
         reservedNames: const {'all', 'allImages'},
         ancestors: {directory.resolveSymbolicLinksSync()},
         isBehindLink: FileSystemEntity.isLinkSync(directory.path),
         settings: settings,
       );

  FolderReader._({
    required this._directory,
    required this._root,
    required this._path,
    required this._chain,
    required this._name,
    required this._className,
    required this._classNames,
    required this._reservedNames,
    required this._ancestors,
    required this._isBehindLink,
    required this._settings,
  });

  /// This folder, its sub-folders named first, then its files, each apart
  /// from the others of its class.
  ///
  /// Throws an [AssetsRootHoldsCode] when the folder holds a Dart file or
  /// a pubspec, an [AssetNameConflict] when a sub-folder has the name of a
  /// group of files next to it, an [AssetNameCollision] when two files or
  /// folders ask for the same getter, and an [AssetSymlinkLoop] when a link
  /// points to a folder that holds it.
  AssetFolder read() {
    final entries = FolderEntries.of(_directory);
    entries.files.forEach(_checkNotCode);
    final names = MemberNames(_chain);
    final orphanVariants = entries.orphanVariantsUnder(_path);
    final variantSubfolderFiles = entries.variantSubfolderFilesUnder(_path);
    final folders = _readFolders(
      subdirectories: entries.folders,
      names: names,
      orphanVariants: orphanVariants,
      variantSubfolderFiles: variantSubfolderFiles,
    );
    final fontFiles = [
      for (final file in entries.files)
        if (AssetKind.of(file.path) == AssetKind.font) file,
    ];
    final fontFamilies = _readFontFamilies(files: fontFiles, names: names);
    final loneFiles = <AssetFile>[];
    final groups = <AssetGroup>[];
    for (final MapEntry(key: stem, value: sameStem) in _byStem([
      for (final file in entries.files)
        if (!fontFiles.contains(file)) file,
    ]).entries) {
      if (sameStem.length == 1) {
        loneFiles.add(
          _loneFile(
            file: sameStem.single,
            stem: stem,
            names: names,
            folders: folders,
          ),
        );
      } else {
        groups.add(
          _group(files: sameStem, stem: stem, names: names, folders: folders),
        );
      }
    }
    return AssetFolder(
      path: _path,
      name: _name,
      chain: _chain,
      className: _className,
      files: [
        ...loneFiles,
        for (final group in groups) ...group.files,
        for (final family in fontFamilies) ...family.files,
      ]..sort((first, second) => first.path.compareTo(second.path)),
      loneFiles: loneFiles,
      groups: groups,
      fontFamilies: fontFamilies,
      folders: folders,
      orphanVariants: orphanVariants,
      variantSubfolderFiles: variantSubfolderFiles,
    );
  }

  /// The [subdirectories] that hold assets, each with a getter from
  /// [names]. A folder without assets gives its getter and its class name
  /// back, its variants without a main file go to [orphanVariants] and the
  /// files under the sub-folders of its variant folders to
  /// [variantSubfolderFiles].
  List<AssetFolder> _readFolders({
    required List<Directory> subdirectories,
    required MemberNames names,
    required List<AssetPath> orphanVariants,
    required List<AssetPath> variantSubfolderFiles,
  }) {
    final folders = <AssetFolder>[];
    for (final subdirectory in subdirectories) {
      final folder = _readerOf(subdirectory: subdirectory, names: names).read();
      if (folder.allFiles.isNotEmpty) {
        folders.add(folder);
      } else {
        orphanVariants.addAll(folder.allOrphanVariants);
        variantSubfolderFiles.addAll(folder.allVariantSubfolderFiles);
        names.release(folder.name);
        _classNames.release(folder.className);
      }
    }
    return folders;
  }

  /// The reader of [subdirectory], with a getter from [names].
  ///
  /// Throws an [AssetSymlinkLoop] when [subdirectory] is a link to this
  /// folder or to one that holds it.
  FolderReader _readerOf({
    required Directory subdirectory,
    required MemberNames names,
  }) {
    final path = _path.child(p.basename(subdirectory.path));
    final realPath = subdirectory.resolveSymbolicLinksSync();
    if (_ancestors.contains(realPath)) {
      throw AssetSymlinkLoop(path);
    }
    final name = names.claim(
      name: memberNameOf(
        text: p.basename(subdirectory.path),
        reserved: _reservedNames,
      ),
      path: path.asFolderEntry,
    );
    final chain = _chain.member(name);
    return FolderReader._(
      directory: subdirectory,
      root: _root,
      path: path,
      chain: chain,
      name: name,
      className: _classNames.claim(privateClassNameOf(chain)),
      classNames: _classNames,
      reservedNames: const {},
      ancestors: {..._ancestors, realPath},
      isBehindLink:
          _isBehindLink || FileSystemEntity.isLinkSync(subdirectory.path),
      settings: _settings,
    );
  }

  /// The font [files] of this folder, one family each with a getter from
  /// [names], in the order of their family names.
  ///
  /// A file declared by hand under `flutter: fonts:` keeps the family
  /// written for it; any other file has the family it says, or its name.
  List<AssetFontFamily> _readFontFamilies({
    required List<File> files,
    required MemberNames names,
  }) {
    final byFamily = <String, List<_FontFileFace>>{};
    for (final file in files) {
      final path = _pathOf(file);
      final read = fontFaceOf(
        bytes: file.readAsBytesSync(),
        fileName: p.basename(file.path),
      );
      final face = FontFace(
        family: _settings.declaredFontFamilies[path] ?? read.family,
        weight: read.weight,
        isItalic: read.isItalic,
      );
      byFamily
          .putIfAbsent(face.family, () => [])
          .add(_FontFileFace(path: path, face: face));
    }
    return [
      for (final family in byFamily.keys.toList()..sort())
        _fontFamily(
          family: family,
          faces: byFamily[family] ?? [],
          names: names,
        ),
    ];
  }

  /// The [family] made of [faces], with a getter from [names].
  AssetFontFamily _fontFamily({
    required String family,
    required List<_FontFileFace> faces,
    required MemberNames names,
  }) {
    final name = names.claim(
      name: memberNameOf(text: family, reserved: _reservedNames),
      path: faces.first.path,
    );
    final chain = _chain.member(name);
    return AssetFontFamily(
      name: name,
      chain: chain,
      family: family,
      files: [
        for (final font in faces)
          AssetFontFile(
            name: name,
            chain: chain,
            path: font.path,
            face: font.face,
            isBehindLink: _isBehindLink,
          ),
      ],
    );
  }

  /// The [files] by the getter their name asks for without its extension
  /// (`logo` for `logo.png` and `logo.svg`), in the order of [files].
  Map<String, List<File>> _byStem(List<File> files) {
    final byStem = <String, List<File>>{};
    for (final file in files) {
      final stem = memberNameOf(
        text: p.basenameWithoutExtension(file.path),
        reserved: _reservedNames,
      );
      byStem.putIfAbsent(stem, () => []).add(file);
    }
    return byStem;
  }

  /// [file], alone with its [stem] in the folder, with a getter from
  /// [names]: its [stem], followed by its extension when one of [folders]
  /// already has it (`logoPng` next to `logo/`).
  AssetFile _loneFile({
    required File file,
    required String stem,
    required MemberNames names,
    required List<AssetFolder> folders,
  }) {
    final wanted = folders.any((folder) => folder.name == stem)
        ? '$stem${pascalCase(_extensionOf(file))}'
        : stem;
    final name = names.claim(name: wanted, path: _pathOf(file));
    return _assetFile(file: file, name: name, chain: _chain.member(name));
  }

  /// The group of [files], which share [stem], with a getter from [names]
  /// and a getter per extension in its own class.
  ///
  /// Throws an [AssetNameConflict] when one of [folders] has the getter
  /// [stem].
  AssetGroup _group({
    required List<File> files,
    required String stem,
    required MemberNames names,
    required List<AssetFolder> folders,
  }) {
    final paths = [for (final file in files) _pathOf(file)];
    for (final folder in folders) {
      if (folder.name == stem) {
        throw AssetNameConflict(
          chain: folder.chain,
          folder: folder.path,
          files: paths,
        );
      }
    }
    final chain = _chain.member(names.claim(name: stem, path: paths.first));
    final extensions = MemberNames(chain);
    return AssetGroup(
      name: stem,
      chain: chain,
      className: _classNames.claim(privateClassNameOf(chain)),
      files: [
        for (final file in files)
          _groupFile(file: file, groupChain: chain, extensions: extensions),
      ],
    );
  }

  /// [file] in the group reached through [groupChain], named after its
  /// extension apart from [extensions], the names already taken in the
  /// group: `png` for `logo.png`, `asset` for a file without extension.
  AssetFile _groupFile({
    required File file,
    required AssetChain groupChain,
    required MemberNames extensions,
  }) {
    final name = extensions.claim(
      name: memberNameOf(text: _extensionOf(file)),
      path: _pathOf(file),
    );
    return _assetFile(file: file, name: name, chain: groupChain.member(name));
  }

  /// The [AssetFile] of [file], named [name] and reached through [chain],
  /// of the kind its extension, its content and the pubspec tell.
  ///
  /// Throws an [InvalidJsonModelAsset] when a JSON file mapped to a model
  /// holds neither an object nor an array.
  AssetFile _assetFile({
    required File file,
    required String name,
    required AssetChain chain,
  }) {
    final path = _pathOf(file);
    final kind = AssetKind.of(path);
    if (kind == AssetKind.json) {
      if (_settings.jsonModelOf(path) case final model?) {
        return AssetJsonModelFile(
          name: name,
          chain: chain,
          path: path,
          model: model,
          shape: _jsonShapeOf(file: file, path: path),
          isBehindLink: _isBehindLink,
        );
      }
    }
    return AssetFile(
      name: name,
      chain: chain,
      path: path,
      isBehindLink: _isBehindLink,
      kind: switch (kind) {
        AssetKind.json when isLottieAnimation(_textOf(file)) =>
          AssetKind.lottie,
        _ => kind,
      },
    );
  }

  /// Whether the JSON [file], at [path], holds an object or an array.
  ///
  /// Throws an [InvalidJsonModelAsset] when it holds something else, or is
  /// not valid JSON.
  static JsonModelShape _jsonShapeOf({
    required File file,
    required AssetPath path,
  }) {
    final Object? json;
    try {
      json = jsonDecode(_textOf(file));
    } on FormatException catch (error) {
      throw InvalidJsonModelAsset(
        path: path,
        problem: 'is not valid JSON (${error.message})',
      );
    }
    return switch (json) {
      Map<String, Object?>() => JsonModelShape.object,
      List<Object?>() => JsonModelShape.list,
      _ => throw InvalidJsonModelAsset(
        path: path,
        problem: 'holds neither an object nor an array',
      ),
    };
  }

  /// The text of [file], read as UTF-8 with its byte order mark left out,
  /// any byte that is not UTF-8 replaced.
  static String _textOf(File file) {
    final text = utf8.decode(file.readAsBytesSync(), allowMalformed: true);
    return text.startsWith('\uFEFF') ? text.substring(1) : text;
  }

  /// Throws an [AssetsRootHoldsCode] when [file] is a Dart file or a
  /// pubspec.
  void _checkNotCode(File file) {
    final base = p.basename(file.path);
    if (base == 'pubspec.yaml' || p.extension(base) == '.dart') {
      throw AssetsRootHoldsCode(root: _root, file: _pathOf(file));
    }
  }

  /// The path of [file] from the root of the app.
  AssetPath _pathOf(File file) => _path.child(p.basename(file.path));

  /// The extension of [file] without its dot, after the last dot only:
  /// `gz` for `archive.tar.gz`, empty for a file without one.
  static String _extensionOf(File file) =>
      p.extension(file.path).replaceFirst('.', '');
}

/// A font file of a folder and the face it holds, before its family has a
/// getter.
final class _FontFileFace {
  final AssetPath path;
  final FontFace face;

  const _FontFileFace({required this.path, required this.face});
}
