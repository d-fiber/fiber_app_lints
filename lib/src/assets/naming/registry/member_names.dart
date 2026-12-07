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

import 'package:fiber_app_lints/src/assets/errors/assets_exception.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_chain.dart';

/// The getters already given in one generated class, each with the file or
/// folder that took it, so that two of them never share a name.
final class MemberNames {
  /// How the code reaches the class, for the message of a collision.
  final AssetChain _chain;

  /// The path of the file or folder that took each name.
  final Map<String, String> _owners = {};

  /// Creates the names of the class the code reaches through [_chain]
  /// (`Assets.images`).
  MemberNames(this._chain);

  /// Gives [name] to [path] (a folder ends with `/`) and returns it.
  ///
  /// Throws an [AssetNameCollision] when another file or folder already
  /// has [name]: numbering one of them would hang on the order of the
  /// names.
  String claim({required String name, required String path}) {
    if (_owners[name] case final owner?) {
      throw AssetNameCollision(
        chain: _chain.member(name),
        paths: [owner, path],
      );
    }
    _owners[name] = path;
    return name;
  }

  /// Gives [name] back, for a folder that turns out to hold no asset.
  void release(String name) => _owners.remove(name);
}
