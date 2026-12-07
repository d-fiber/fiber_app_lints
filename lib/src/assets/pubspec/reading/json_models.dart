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
import 'package:fiber_app_lints/src/assets/tree/model/asset_json_model.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// The key of `pubspec.yaml` that holds the settings of `fiber_app`.
const String fiberAppKey = 'fiber_app';

/// The key, under [fiberAppKey], that holds the settings of the assets
/// commands.
const String settingsKey = 'assets';

/// The JSON files the pubspec [yaml] maps to a model of the app, under
/// `fiber_app: assets: json:`, in the order it lists them:
///
/// ```yaml
/// fiber_app:
///   assets:
///     json:
///       assets/data/products.json:
///         model: Product
///         import: package:services/services.dart
/// ```
///
/// The mapping lives in the pubspec so that every way of running the
/// commands sees it: `dart run fiber_app:assets`, `fiber assets`,
/// `fiber build --all`, `fiber watch` and the `unused_asset` lint.
///
/// Throws an [InvalidPubspec] when `fiber_app: assets:` is not a map of
/// known settings, or a mapping does not name a `.json` file, a model class
/// and the `package:` URI of a Dart library.
List<AssetJsonModel> jsonModelsOf(String yaml) {
  final settings = switch (loadYaml(yaml)) {
    final Map<Object?, Object?> document => _assetSettingsOf(
      document[fiberAppKey],
    ),
    _ => null,
  };
  switch (settings) {
    case null:
      return const [];
    case final Map<Object?, Object?> settings:
      for (final key in settings.keys) {
        if (key != 'json') {
          throw InvalidPubspec(
            'has a setting $fiberAppKey: $settingsKey: $key: that the assets '
            'commands do not know (only json:)',
          );
        }
      }
      return _modelsOf(settings['json']);
    default:
      throw const InvalidPubspec(
        'has a $fiberAppKey: $settingsKey: entry that is not a map',
      );
  }
}

/// The value of `assets:` in [fiberApp], the value of `fiber_app:`.
Object? _assetSettingsOf(Object? fiberApp) => switch (fiberApp) {
  null => null,
  final Map<Object?, Object?> settings => settings[settingsKey],
  _ => throw const InvalidPubspec(
    'has a $fiberAppKey: entry that is not a map',
  ),
};

/// The mappings of [json], the value of `fiber_app: assets: json:`.
List<AssetJsonModel> _modelsOf(Object? json) => switch (json) {
  null => const [],
  final Map<Object?, Object?> files => [
    for (final MapEntry(key: asset, value: mapping) in files.entries)
      _modelOf(asset: asset, mapping: mapping),
  ],
  _ => throw const InvalidPubspec(
    'has a $fiberAppKey: $settingsKey: json: entry that is not a map of JSON files',
  ),
};

/// The mapping of the JSON file [asset] described by [mapping].
AssetJsonModel _modelOf({required Object? asset, required Object? mapping}) {
  if (asset is! String || p.posix.extension(asset) != '.json') {
    throw InvalidPubspec(
      'maps $asset under $fiberAppKey: $settingsKey: json:, which is not the path of a '
      '.json file',
    );
  }
  if (mapping case final Map<Object?, Object?> fields when fields.length == 2) {
    if (fields case {
      'model': final String model,
      'import': final String library,
    }) {
      return _checkedModel(asset: asset, model: model, library: library);
    }
  }
  throw InvalidPubspec(
    'maps $asset under $fiberAppKey: $settingsKey: json: without exactly a model: and an '
    'import:',
  );
}

/// The mapping of [asset] to [model] from [library], checked.
AssetJsonModel _checkedModel({
  required String asset,
  required String model,
  required String library,
}) {
  if (!RegExp(r'^[A-Za-z_$][\w$]*$').hasMatch(model)) {
    throw InvalidPubspec(
      'maps $asset to $model, which is not the name of a Dart class',
    );
  }
  final uri = Uri.tryParse(library);
  if (uri == null || !uri.isScheme('package') || !library.endsWith('.dart')) {
    throw InvalidPubspec(
      'maps $asset to a model imported from $library, which is not the '
      'package: URI of a Dart library',
    );
  }
  return AssetJsonModel(
    asset: p.posix.normalize(asset),
    model: model,
    library: library,
  );
}
