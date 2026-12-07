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

import 'package:path/path.dart' as p;

/// What a file of the assets folder is, and so what its getter gives: a
/// typed asset of `package:fiber_app/fiber_app.dart`.
///
/// The extension tells most kinds. A `.json` file is told by its content
/// too: an animation exported for Lottie is a [lottie], a data file a
/// [json]. Any file no other kind claims is a [binary], whose bytes load.
///
/// ```dart
/// AssetKind.of('assets/images/logo.PNG'); // AssetKind.image
/// AssetKind.of('assets/videos/intro.mp4'); // AssetKind.binary
/// ```
enum AssetKind {
  /// An image Flutter decodes on every platform, drawn by `Image.asset`.
  image(
    typeName: 'GenAssetImage',
    extensions: ['png', 'jpg', 'jpeg', 'webp', 'gif', 'bmp', 'wbmp'],
  ),

  /// A vector image.
  svg(typeName: 'GenAssetSvg', extensions: ['svg']),

  /// A JSON file of data, decoded by its `get()`.
  json(typeName: 'GenAssetJsonFile', extensions: ['json']),

  /// A JSON file read into a model of the app, as `pubspec.yaml` maps it
  /// under `fiber_app: assets: json:`.
  jsonModel(typeName: 'GenAssetModelFile', extensions: []),

  /// A CSV file, split into rows by its `get()`, its delimiter found from
  /// its first line.
  csv(typeName: 'GenAssetCsvFile', extensions: ['csv']),

  /// A CSV file whose cells are split by tabs.
  tsv(typeName: 'GenAssetCsvFile', extensions: ['tsv']),

  /// A text file, read whole by its `get()`.
  text(
    typeName: 'GenAssetTextFile',
    extensions: ['txt', 'md', 'yaml', 'yml', 'xml', 'html', 'htm'],
  ),

  /// A font file, given with the other files of its family as one
  /// `GenAssetFont`, and declared under `flutter: fonts:`.
  font(typeName: 'GenAssetFont', extensions: ['ttf', 'otf']),

  /// A fragment shader, declared under `flutter: shaders:` and compiled by
  /// the build.
  shader(typeName: 'GenAssetShader', extensions: ['frag']),

  /// A Lottie animation: a `.lottie` archive, or a `.json` file whose
  /// content is an animation.
  lottie(typeName: 'GenAssetLottie', extensions: ['lottie']),

  /// A sound, whose bytes load: playing it is the job of the app.
  audio(
    typeName: 'GenAssetAudio',
    extensions: ['mp3', 'wav', 'm4a', 'aac', 'ogg', 'flac'],
  ),

  /// Any other file, such as a video or a PDF, whose bytes load.
  binary(typeName: 'GenAssetBinary', extensions: []);

  /// The type of its getter in the generated code.
  final String typeName;

  /// The extensions of its files, in lower case and without their dot.
  final List<String> extensions;

  const AssetKind({required this.typeName, required this.extensions});

  /// The kind of the file at [path], from its extension in any case.
  ///
  /// A `.json` file gives [json]: only its content tells a [lottie] apart,
  /// which the reader of the assets folder checks.
  static AssetKind of(String path) {
    final extension = p.posix.extension(path).replaceFirst('.', '');
    return values.firstWhere(
      (kind) => kind.extensions.contains(extension.toLowerCase()),
      orElse: () => binary,
    );
  }

  /// Whether Flutter declares its files in a section of their own of
  /// `pubspec.yaml` (`fonts:`, `shaders:`) rather than under `assets:`.
  bool get hasOwnSection => this == font || this == shader;

  /// The expression that gives a file of this kind whose path is written
  /// [literal]: `GenAssetImage('assets/logo.png')`.
  String valueOf(String literal) => switch (this) {
    tsv => '$typeName($literal, delimiter: GenAssetCsvDelimiter.tab)',
    _ => '$typeName($literal)',
  };
}
