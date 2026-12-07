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

/// How the content of a JSON file read into a model is shaped.
enum JsonModelShape {
  /// One object: `get()` gives one model.
  object,

  /// An array of objects: `get()` gives a list of models.
  list,
}

/// A model of the app that a JSON asset is read into, as `pubspec.yaml`
/// maps it under `fiber_app: assets: json:`:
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
/// The generated file imports [library] and reads the file with the
/// `fromJson` of [model], the one a `@Json` model has.
final class AssetJsonModel {
  /// The JSON file, from the root of the app
  /// (`assets/data/products.json`).
  final String asset;

  /// The class of the model (`Product`).
  final String model;

  /// The library that declares or exports [model]
  /// (`package:services/services.dart`).
  final String library;

  /// Creates the mapping of [asset] to [model], declared in [library].
  const AssetJsonModel({
    required this.asset,
    required this.model,
    required this.library,
  });
}
