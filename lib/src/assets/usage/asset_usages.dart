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
import 'package:fiber_app_lints/src/assets/tree/model/asset_member.dart';
import 'package:fiber_app_lints/src/assets/usage/asset_source_visitor.dart';
import 'package:fiber_app_lints/src/assets/usage/usage_evidence.dart';

/// What the Dart code and the pubspec of an app say about its assets,
/// gathered source by source, and the assets they never use.
///
/// Only code counts: a path or a getter written in a comment does not keep
/// an asset.
///
/// ```dart
/// final usages = AssetUsages()..addSource("Image.asset(Assets.logo);");
/// usages.unusedIn(assets); // every file but assets/logo.png
/// ```
final class AssetUsages {
  /// The `Assets` chains the code reaches.
  final ReachedChains _chains = ReachedChains();

  /// The texts of the code and of the pubspec.
  final WrittenPaths _paths = WrittenPaths();

  /// The same texts, as font family names.
  final FontFamilyNames _families = FontFamilyNames();

  /// The starts of the interpolated paths of the code.
  final PathStarts _pathStarts = PathStarts();

  /// The ends of the interpolated paths of the code.
  final PathEnds _pathEnds = PathEnds();

  /// Adds what the Dart [source] says, even when it does not compile.
  void addSource(String source) {
    final visitor = AssetSourceVisitor();
    parseString(
      content: source,
      throwIfDiagnostics: false,
    ).unit.accept(visitor);
    visitor.chains.forEach(_chains.add);
    visitor.texts.forEach(_addText);
    visitor.pathStarts.forEach(_pathStarts.add);
    visitor.pathEnds.forEach(_pathEnds.add);
  }

  /// Adds [texts] found elsewhere (the pubspec), as if the code held them.
  void addTexts(Iterable<String> texts) => texts.forEach(_addText);

  /// Adds [text], as a path and as a font family.
  void _addText(String text) {
    _paths.add(text);
    _families.add(text);
  }

  /// The files of [root] that nothing uses, in the order of
  /// [AssetFolder.allFiles].
  ///
  /// A file is used when the code reaches it through `Assets`, or reaches
  /// its folder or group as a whole, or writes its path, or starts an
  /// interpolated path with its folder, or ends one with its name from a
  /// `/`. Reading `Assets.images.logo.png` uses `logo.png` only, not
  /// `logo.svg`, and `Assets.all` uses none. A font file is also used when
  /// the code writes its family name, and every file of a family is used
  /// as one.
  List<AssetFile> unusedIn(AssetFolder root) {
    final evidences = <UsageEvidence>[
      _paths,
      _families,
      _pathStarts,
      _pathEnds,
      _chains,
    ];
    return [
      for (final file in root.allFiles)
        if (!evidences.any((evidence) => evidence.covers(file))) file,
    ];
  }
}
