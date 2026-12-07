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

import 'package:fiber_app_lints/src/assets/tree/model/asset_path.dart';
import 'package:fiber_app_lints/src/assets/tree/reading/variant_folder.dart';
import 'package:path/path.dart' as p;

/// What one folder of assets holds on the disk, sorted by path, its hidden
/// entries (`.DS_Store`) left out.
final class FolderEntries {
  /// Its sub-folders, resolution variant folders aside.
  final List<Directory> folders;

  /// Its folders of resolution variants (`2.0x`).
  final List<Directory> variantFolders;

  /// Its files.
  final List<File> files;

  const FolderEntries._({
    required this.folders,
    required this.variantFolders,
    required this.files,
  });

  /// The entries of [directory], following symbolic links as Flutter
  /// does.
  factory FolderEntries.of(Directory directory) {
    final folders = <Directory>[];
    final variantFolders = <Directory>[];
    final files = <File>[];
    for (final entry in _visibleEntriesOf(directory)) {
      switch (entry) {
        case Directory() when isVariantFolder(entry.path):
          variantFolders.add(entry);
        case Directory():
          folders.add(entry);
        case File():
          files.add(entry);
      }
    }
    return FolderEntries._(
      folders: folders,
      variantFolders: variantFolders,
      files: files,
    );
  }

  /// The files of [variantFolders] that have no main file in [files], as
  /// paths under [folder], the path of this folder from the root of the
  /// app: `assets/images/2.0x/badge.png` without `assets/images/badge.png`.
  List<AssetPath> orphanVariantsUnder(AssetPath folder) {
    final mainFiles = {for (final file in files) p.basename(file.path)};
    return [
      for (final variantFolder in variantFolders)
        for (final variant in _visibleEntriesOf(variantFolder))
          if (variant is File && !mainFiles.contains(p.basename(variant.path)))
            folder
                .child(p.basename(variantFolder.path))
                .child(p.basename(variant.path)),
    ];
  }

  /// The files under the sub-folders of [variantFolders], at any depth, as
  /// paths under [folder], the path of this folder from the root of the
  /// app: `assets/images/2.0x/icons/home.png`.
  ///
  /// Flutter looks for a variant right inside `2.0x/` only, so these files
  /// are never loaded as variants.
  List<AssetPath> variantSubfolderFilesUnder(AssetPath folder) => [
    for (final variantFolder in variantFolders)
      for (final subfolder in _realFoldersIn(variantFolder))
        for (final file in _visibleFilesUnder(subfolder))
          folder.child(
            p.posix.joinAll(
              p.split(
                p.relative(file.path, from: p.dirname(variantFolder.path)),
              ),
            ),
          ),
  ];

  /// The visible files under [directory], at any depth, the files of each
  /// folder sorted by path and listed before its sub-folders.
  static Iterable<File> _visibleFilesUnder(Directory directory) sync* {
    for (final entry in _visibleEntriesOf(directory)) {
      if (entry is File) {
        yield entry;
      }
    }
    for (final subfolder in _realFoldersIn(directory)) {
      yield* _visibleFilesUnder(subfolder);
    }
  }

  /// The visible folders right inside [directory] that are not links, so
  /// that a link that loops cannot make a listing endless.
  static Iterable<Directory> _realFoldersIn(Directory directory) =>
      _visibleEntriesOf(directory)
          .whereType<Directory>()
          .where((folder) => !FileSystemEntity.isLinkSync(folder.path));

  /// The entries right inside [directory] but the hidden ones, sorted by
  /// path.
  static List<FileSystemEntity> _visibleEntriesOf(Directory directory) => [
    for (final entry in directory.listSync())
      if (!p.basename(entry.path).startsWith('.')) entry,
  ]..sort((first, second) => first.path.compareTo(second.path));
}
