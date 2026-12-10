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

/// The reading of the assets of an app that both `fiber_app` and the rules
/// share: the asset tree, the `flutter:` section of the pubspec and the
/// getters the code uses. `dart run fiber_app:assets` writes from it, and
/// `assets_unused` and `assets_clean` find the unused assets with it, so
/// every command agrees with the rules.
library;

export 'package:fiber_app_lints/src/assets/errors/assets_exception.dart';
export 'package:fiber_app_lints/src/assets/input/asset_option.dart';
export 'package:fiber_app_lints/src/assets/input/asset_options.dart';
export 'package:fiber_app_lints/src/assets/input/clean_mode.dart';
export 'package:fiber_app_lints/src/assets/naming/identifiers/class_name.dart';
export 'package:fiber_app_lints/src/assets/naming/identifiers/dart_identifier.dart';
export 'package:fiber_app_lints/src/assets/naming/identifiers/member_name.dart';
export 'package:fiber_app_lints/src/assets/naming/registry/class_names.dart';
export 'package:fiber_app_lints/src/assets/naming/registry/member_names.dart';
export 'package:fiber_app_lints/src/assets/naming/words/latin_accents.dart';
export 'package:fiber_app_lints/src/assets/naming/words/word_case.dart';
export 'package:fiber_app_lints/src/assets/pubspec/reading/asset_entries.dart';
export 'package:fiber_app_lints/src/assets/pubspec/reading/declared_assets.dart';
export 'package:fiber_app_lints/src/assets/pubspec/reading/json_models.dart';
export 'package:fiber_app_lints/src/assets/pubspec/reading/pubspec_file.dart';
export 'package:fiber_app_lints/src/assets/pubspec/reading/pubspec_texts.dart';
export 'package:fiber_app_lints/src/assets/tree/model/asset_chain.dart';
export 'package:fiber_app_lints/src/assets/tree/model/asset_json_model.dart';
export 'package:fiber_app_lints/src/assets/tree/model/asset_kind.dart';
export 'package:fiber_app_lints/src/assets/tree/model/asset_member.dart';
export 'package:fiber_app_lints/src/assets/tree/model/asset_path.dart';
export 'package:fiber_app_lints/src/assets/tree/model/font_face.dart';
export 'package:fiber_app_lints/src/assets/tree/reading/asset_settings.dart';
export 'package:fiber_app_lints/src/assets/tree/reading/asset_tree_reader.dart';
export 'package:fiber_app_lints/src/assets/tree/reading/folder_entries.dart';
export 'package:fiber_app_lints/src/assets/tree/reading/folder_reader.dart';
export 'package:fiber_app_lints/src/assets/tree/reading/font_face_reader.dart';
export 'package:fiber_app_lints/src/assets/tree/reading/lottie_detection.dart';
export 'package:fiber_app_lints/src/assets/tree/reading/variant_folder.dart';
export 'package:fiber_app_lints/src/assets/usage/asset_source_visitor.dart';
export 'package:fiber_app_lints/src/assets/usage/asset_usages.dart';
export 'package:fiber_app_lints/src/assets/usage/usage_evidence.dart';
export 'package:fiber_app_lints/src/command/command_exit.dart';
