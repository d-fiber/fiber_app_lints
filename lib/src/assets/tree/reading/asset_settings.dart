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

import 'package:fiber_app_lints/src/assets/pubspec/reading/declared_assets.dart'
    as declared;
import 'package:fiber_app_lints/src/assets/pubspec/reading/json_models.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_json_model.dart';

/// What `pubspec.yaml` tells the reader of the assets folder about the
/// kind of some files, beyond their extension and their content.
///
/// ```dart
/// final settings = AssetSettings.ofPubspec(File('pubspec.yaml').readAsStringSync());
/// settings.jsonModels.first.model; // Product
/// ```
final class AssetSettings {
  /// The settings of an app without a pubspec: no JSON mapped to a model,
  /// no font declared by hand.
  static const AssetSettings none = AssetSettings();

  /// The JSON files read into a model, under `fiber_app: assets: json:`.
  final List<AssetJsonModel> jsonModels;

  /// The family of each font file declared by hand under
  /// `flutter: fonts:`, by path, which wins over what the file says.
  final Map<String, String> declaredFontFamilies;

  /// Creates the settings.
  const AssetSettings({
    this.jsonModels = const [],
    this.declaredFontFamilies = const {},
  });

  /// The settings the pubspec [yaml] holds.
  ///
  /// Throws an `InvalidPubspec` when `fiber_app: assets:` is malformed.
  factory AssetSettings.ofPubspec(String yaml) => AssetSettings(
    jsonModels: jsonModelsOf(yaml),
    declaredFontFamilies: declared.declaredFontFamilies(yaml),
  );

  /// The model the JSON file at [path] is mapped to, or `null`.
  AssetJsonModel? jsonModelOf(String path) {
    for (final model in jsonModels) {
      if (model.asset == path) return model;
    }
    return null;
  }
}
