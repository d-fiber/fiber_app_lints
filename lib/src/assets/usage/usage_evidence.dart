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
import 'package:fiber_app_lints/src/assets/tree/model/asset_member.dart';

/// One kind of sign, gathered from the code and the pubspec, that an asset
/// is used.
///
/// An asset is used as soon as one evidence [covers] it.
sealed class UsageEvidence {
  /// Whether this evidence shows that [file] is used.
  bool covers(AssetFile file);
}

/// The `Assets` chains the code reaches.
///
/// A file is covered when the code reaches it (`Assets.images.icons.home`,
/// or `Assets.images.logo.png` for a file of a group), alone or followed by
/// more (`.length`), or reaches its folder or its group as a whole
/// (`Assets.images` or `Assets.images.logo` given to a function). The bare
/// `Assets` covers nothing, and `Assets.all` covers no file.
final class ReachedChains extends UsageEvidence {
  /// The chains met, exactly as written.
  final Set<AssetChain> _chains = {};

  /// The chains met and each of their starts, by which a file is reached
  /// when the code goes further than its chain.
  final Set<AssetChain> _reached = {};

  /// Adds [chain], met in the code.
  void add(AssetChain chain) {
    _chains.add(chain);
    _reached
      ..add(chain)
      ..addAll(chain.starts);
  }

  @override
  bool covers(AssetFile file) =>
      _reached.contains(file.chain) ||
      file.chain.starts.any(
        (start) => start != AssetChain.root && _chains.contains(start),
      );
}

/// The texts of the code and of the pubspec.
///
/// A file is covered when one of them is its path
/// (`'assets/images/logo.png'`), also from a package
/// (`'packages/shop/assets/images/logo.png'`).
final class WrittenPaths extends UsageEvidence {
  /// The texts met, and those that start with `packages/<name>/` without
  /// that start.
  final Set<String> _paths = {};

  /// Adds [text], met in the code or the pubspec.
  void add(String text) {
    _paths.add(text);
    if (_withoutPackage(text) case final path?) {
      _paths.add(path);
    }
  }

  @override
  bool covers(AssetFile file) => _paths.contains(file.path);

  /// [text] without its `packages/<name>/` start, or `null` when it has
  /// none.
  static String? _withoutPackage(String text) {
    const packages = 'packages/';
    if (!text.startsWith(packages)) return null;
    final slash = text.indexOf('/', packages.length);
    return slash == -1 ? null : text.substring(slash + 1);
  }
}

/// The starts of the interpolated paths of the code.
///
/// A file is covered when one of them starts its path:
/// `'assets/images/$name.png'` covers every file of `assets/images/`.
final class PathStarts extends UsageEvidence {
  /// The starts met.
  final Set<String> _starts = {};

  /// Adds [start], the text before the first interpolation of a path.
  void add(String start) => _starts.add(start);

  @override
  bool covers(AssetFile file) => _starts.any(file.path.startsWith);
}

/// The ends of the interpolated paths of the code, from their last `/` on.
///
/// A file is covered when one of them ends its path: `'$folder/logo.png'`
/// covers every `logo.png`.
final class PathEnds extends UsageEvidence {
  /// The ends met.
  final Set<String> _ends = {};

  /// Adds [end], the text after the last interpolation of a path, from
  /// its last `/` on.
  void add(String end) => _ends.add(end);

  @override
  bool covers(AssetFile file) => _ends.any(file.path.endsWith);
}

/// The texts of the code and of the pubspec, read as font family names.
///
/// A font file is covered when one of them is its family: a text style
/// that writes `fontFamily: 'Poppins'` uses every file of Poppins, as
/// `Assets.fonts.poppins` does.
final class FontFamilyNames extends UsageEvidence {
  /// The texts met.
  final Set<String> _names = {};

  /// Adds [text], met in the code or the pubspec.
  void add(String text) => _names.add(text);

  @override
  bool covers(AssetFile file) =>
      file is AssetFontFile && _names.contains(file.face.family);
}
