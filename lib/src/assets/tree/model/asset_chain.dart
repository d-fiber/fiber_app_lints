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

/// How the code of the app reaches an asset, a folder or a group through
/// the generated class: `Assets.images.logo.png`.
///
/// `unused` looks for chains in the code, and `clean` renames the chains
/// that a deletion changed.
///
/// ```dart
/// AssetChain.root.member('images').member('logo'); // Assets.images.logo
/// ```
extension type const AssetChain(String value) implements String {
  /// The chain of the root folder, the generated class itself: `Assets`.
  static const AssetChain root = AssetChain('Assets');

  /// The chain of [name], a member of what this chain reaches.
  AssetChain member(String name) => AssetChain('$value.$name');

  /// Each start of this chain cut before a dot, the shortest first:
  /// `Assets` and `Assets.images` for `Assets.images.logo`.
  ///
  /// These are the folders and the group that hold what the chain
  /// reaches.
  Iterable<AssetChain> get starts sync* {
    for (
      var index = value.indexOf('.');
      index != -1;
      index = value.indexOf('.', index + 1)
    ) {
      yield AssetChain(value.substring(0, index));
    }
  }

  /// The members of this chain after `Assets`: `[images, logo]` for
  /// `Assets.images.logo`.
  Iterable<String> get members => value.split('.').skip(1);
}
