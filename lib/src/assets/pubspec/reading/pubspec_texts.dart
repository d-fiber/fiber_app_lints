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

import 'package:fiber_app_lints/src/assets/pubspec/reading/json_models.dart';
import 'package:yaml/yaml.dart';

/// The sections of `flutter:` that declare files rather than use them.
const List<String> _declarations = ['assets', 'fonts', 'shaders'];

/// Every text of the pubspec [yaml], at any depth, but the lists under
/// `flutter: assets:`, `flutter: fonts:` and `flutter: shaders:`, and the
/// settings of `fiber_app:`, which hold those of the assets commands.
///
/// The assets named by the settings of other tools
/// (`flutter_launcher_icons`, `flutter_native_splash`) count as used;
/// being declared, which the `assets` command does for every file, does
/// not. A font is used by its family name in the code, a shader by its
/// getter or its path.
Set<String> pubspecTexts(String yaml) {
  final texts = <String>{};
  if (loadYaml(yaml) case final Map<Object?, Object?> document) {
    for (final MapEntry(:key, :value) in document.entries) {
      if (key == 'flutter' && value is Map<Object?, Object?>) {
        for (final MapEntry(:key, :value) in value.entries) {
          if (!_declarations.contains(key)) {
            _addTexts(node: value, texts: texts);
          }
        }
      } else if (key != fiberAppKey) {
        _addTexts(node: value, texts: texts);
      }
    }
  }
  return texts;
}

/// Adds to [texts] every text of [node], at any depth.
void _addTexts({required Object? node, required Set<String> texts}) {
  switch (node) {
    case final String text:
      texts.add(text);
    case final Map<Object?, Object?> map:
      for (final value in map.values) {
        _addTexts(node: value, texts: texts);
      }
    case final List<Object?> list:
      for (final item in list) {
        _addTexts(node: item, texts: texts);
      }
  }
}
