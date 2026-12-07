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

import 'package:fiber_app_lints/src/assets/tree/model/asset_chain.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_json_model.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_kind.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_path.dart';
import 'package:fiber_app_lints/src/assets/tree/model/font_face.dart';

/// A member of a generated class: a sub-folder, a group of files that
/// share a name, a font family, or a file.
///
/// The tree of the assets folder is made of these kinds, so a `switch`
/// over them tells at compile time where a new kind would need its own
/// code:
///
/// ```dart
/// final type = switch (member) {
///   AssetFile(:final kind) => kind.typeName,
///   AssetFontFamily() => 'GenAssetFont',
///   AssetContainer(:final className) => className,
/// };
/// ```
sealed class AssetMember {
  /// Its getter in the class that holds it (`images`, `logo`, `png`),
  /// empty for the root folder.
  final String name;

  /// How the code reaches it: `Assets.images`, `Assets.images.logo.png`.
  final AssetChain chain;

  /// Creates the member [name], reached through [chain].
  const AssetMember({required this.name, required this.chain});
}

/// A member written as a class of its own, whose getter gives an instance
/// of that class: a folder or a group.
sealed class AssetContainer extends AssetMember {
  /// The name of its generated class: `Assets` for the root folder, else a
  /// private class named after its chain (`_ImagesLogo`), followed by a
  /// number when another class of the file already has that name.
  final String className;

  /// Creates the container [name], reached through [chain] and written as
  /// the class [className].
  const AssetContainer({
    required super.name,
    required super.chain,
    required this.className,
  });

  /// The members of its class, in the order the generated file lists them.
  List<AssetMember> get members;
}

/// One folder of assets, with its files and its sub-folders.
final class AssetFolder extends AssetContainer {
  /// The folder, from the root of the app (`assets/images`).
  final AssetPath path;

  /// Every file right inside it, sorted by path.
  final List<AssetFile> files;

  /// The files of [files] with a getter of their own in [className], each
  /// alone with its name in the folder (`Assets.images.icons.home`).
  final List<AssetFile> loneFiles;

  /// The files of [files] that share a name, one group per name
  /// (`Assets.images.logo.png` and `Assets.images.logo.svg`).
  final List<AssetGroup> groups;

  /// The font files of [files], one getter per family
  /// (`Assets.fonts.poppins` for `Poppins-Regular.ttf` and
  /// `Poppins-Bold.ttf`).
  final List<AssetFontFamily> fontFamilies;

  /// Its sub-folders that hold assets.
  final List<AssetFolder> folders;

  /// The files of its resolution variant folders without a main file in
  /// it (`images/2.0x/badge.png` without `images/badge.png`): Flutter never
  /// loads them, so they get no getter.
  final List<AssetPath> orphanVariants;

  /// The files under a sub-folder of its resolution variant folders
  /// (`images/2.0x/icons/home.png`): Flutter looks for a variant right
  /// inside `2.0x/` only and never loads them, so they get no getter.
  final List<AssetPath> variantSubfolderFiles;

  /// Creates the folder [path], reached through [chain] and written as the
  /// class [className].
  ///
  /// [files] lists every file right inside it, whether alone with its name
  /// ([loneFiles]) or in one of [groups].
  const AssetFolder({
    required this.path,
    required super.name,
    required super.chain,
    required super.className,
    required this.files,
    required this.loneFiles,
    required this.groups,
    required this.folders,
    required this.orphanVariants,
    this.fontFamilies = const [],
    this.variantSubfolderFiles = const [],
  });

  /// Its sub-folders, then its groups, then its font families, then its
  /// lone files.
  @override
  List<AssetMember> get members => [
    ...folders,
    ...groups,
    ...fontFamilies,
    ...loneFiles,
  ];

  /// This folder and every folder under it, each before its sub-folders.
  Iterable<AssetFolder> get allFolders sync* {
    yield this;
    for (final folder in folders) {
      yield* folder.allFolders;
    }
  }

  /// Every file under this folder, at any depth, folder by folder.
  Iterable<AssetFile> get allFiles =>
      allFolders.expand((folder) => folder.files);

  /// Every resolution variant without a main file under this folder, as
  /// [orphanVariants] tells.
  Iterable<AssetPath> get allOrphanVariants =>
      allFolders.expand((folder) => folder.orphanVariants);

  /// Every file under a sub-folder of a resolution variant folder under
  /// this folder, as [variantSubfolderFiles] tells.
  Iterable<AssetPath> get allVariantSubfolderFiles =>
      allFolders.expand((folder) => folder.variantSubfolderFiles);
}

/// The files of one folder that share a name and differ by their extension
/// (`logo.png` and `logo.svg`), reached through one getter whose class has
/// a getter per extension:
///
/// ```dart
/// Image.asset(Assets.images.logo.png)
/// SvgPicture.asset(Assets.images.logo.svg)
/// ```
final class AssetGroup extends AssetContainer {
  /// Its files, by path, each named after its extension (`png`, `svg`).
  final List<AssetFile> files;

  /// Creates the group [name], reached through [chain], written as the
  /// class [className] that holds [files].
  const AssetGroup({
    required super.name,
    required super.chain,
    required super.className,
    required this.files,
  });

  @override
  List<AssetMember> get members => files;
}

/// The font files of one folder that belong to one family
/// (`Poppins-Regular.ttf`, `Poppins-Bold.ttf`), reached through one getter
/// that gives the family: `Assets.fonts.poppins`.
///
/// Flutter picks the file of a weight and a style by itself, so the code
/// names the family only.
final class AssetFontFamily extends AssetMember {
  /// The family, as Flutter knows it (`Poppins`).
  final String family;

  /// Its files, by path, each reached through the [chain] of the family.
  final List<AssetFontFile> files;

  /// Creates the family [family], whose getter is [name], reached through
  /// [chain], made of [files].
  const AssetFontFamily({
    required super.name,
    required super.chain,
    required this.family,
    required this.files,
  });
}

/// One asset file, with the getter that gives it.
base class AssetFile extends AssetMember {
  /// Its path from the root of the app (`assets/images/logo.png`).
  final AssetPath path;

  /// What the file is, when its content told it, `null` to tell it from
  /// its extension.
  final AssetKind? _kind;

  /// Whether the file is under a symbolic link to a folder
  /// (`assets/shared/` linked to a folder of another package): deleting it
  /// would delete the file the link points to, outside the app, so `clean`
  /// keeps it.
  final bool isBehindLink;

  /// Creates the file [path], named [name] and reached through [chain],
  /// under a symbolic link to a folder when [isBehindLink].
  ///
  /// `kind` is what its content told, when its extension is not enough
  /// (a `.json` file that is a Lottie animation).
  const AssetFile({
    required super.name,
    required super.chain,
    required this.path,
    this.isBehindLink = false,
    this._kind,
  });

  /// What the file is, and so what its getter gives.
  AssetKind get kind => _kind ?? AssetKind.of(path);

  @override
  String toString() => path;
}

/// A font file, with the face it holds, read from the file or its name.
final class AssetFontFile extends AssetFile {
  /// The family, the weight and the style of the font.
  final FontFace face;

  /// Creates the font file [path] holding [face], reached through [chain],
  /// the chain of its family.
  const AssetFontFile({
    required super.name,
    required super.chain,
    required super.path,
    required this.face,
    super.isBehindLink,
  }) : super(kind: AssetKind.font);
}

/// A JSON file that `get()` reads into a model of the app, as
/// `pubspec.yaml` maps it under `fiber_app: assets: json:`.
final class AssetJsonModelFile extends AssetFile {
  /// The model it is read into, and the library that declares it.
  final AssetJsonModel model;

  /// Whether the file holds one object or a list of them.
  final JsonModelShape shape;

  /// Creates the JSON file [path], read into [model] in the [shape] of its
  /// content.
  const AssetJsonModelFile({
    required super.name,
    required super.chain,
    required super.path,
    required this.model,
    required this.shape,
    super.isBehindLink,
  }) : super(kind: AssetKind.jsonModel);
}
