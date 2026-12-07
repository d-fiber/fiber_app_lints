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

import 'package:fiber_app_lints/src/assets/pubspec/reading/asset_entries.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// The paths under `flutter: assets:` in the pubspec [yaml], folders with a
/// trailing `/`. An entry can be a path or a map with a `path` (flavors).
Set<String> declaredAssets(String yaml) => {
  for (final path in assetEntryPathsOf(yaml)) ?path,
};

/// The files of the fonts under `flutter: fonts:` in the pubspec [yaml],
/// which the app already ships without an `assets:` entry.
Set<String> fontAssets(String yaml) => declaredFontFamilies(yaml).keys.toSet();

/// The family each font file under `flutter: fonts:` in the pubspec [yaml]
/// belongs to, by the path of the file (`assets/fonts/Poppins-Bold.ttf`).
///
/// A file declared by hand keeps the family written for it, which is the
/// one Flutter registers it under.
Map<String, String> declaredFontFamilies(String yaml) {
  final families = switch (loadYaml(yaml)) {
    {'flutter': {'fonts': final List<Object?> families}} => families,
    _ => const <Object?>[],
  };
  return {
    for (final family in families)
      if (family case {
        'family': final String name,
        'fonts': final List<Object?> fonts,
      })
        for (final font in fonts)
          if (font case {'asset': final String asset})
            p.posix.normalize(asset): name,
  };
}

/// The shaders under `flutter: shaders:` in the pubspec [yaml], each a
/// path (`assets/shaders/blur.frag`).
Set<String> declaredShaders(String yaml) => switch (loadYaml(yaml)) {
  {'flutter': {'shaders': final List<Object?> shaders}} => {
    for (final shader in shaders)
      if (shader case final String path) p.posix.normalize(path),
  },
  _ => const {},
};
