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

import 'package:fiber_app_lints/src/assets/input/asset_option.dart';
import 'package:fiber_app_lints/src/assets/input/clean_mode.dart';
import 'package:path/path.dart' as p;

/// The options of the commands of assets, read from the command line.
///
/// Every command takes every option, so a CI script can pass the same
/// `--root` and `--output` to all three; each command reads the options it
/// needs.
final class AssetOptions {
  /// The assets folder when `--root` is not given.
  static const String defaultRoot = 'assets';

  /// The generated file when `--output` is not given.
  static const String defaultOutput = 'lib/gen/app/assets.g.dart';

  /// The folder of the assets, from the root of the app (`assets`).
  final String root;

  /// The generated file (`lib/gen/app/assets.g.dart`).
  final String output;

  /// Whether the tests also count as users of the assets
  /// (`--include-test`).
  final bool isIncludingTests;

  /// Whether finding unused assets makes `unused` fail, for CI (`--fail`).
  final bool isFailingOnUnused;

  /// What `clean` does: ask first, go ahead (`--yes`) or only show
  /// (`--dry-run`).
  final CleanMode cleanMode;

  /// The library the generated file imports the typed assets from
  /// (`--import`), `null` to choose it from the pubspec.
  final String? runtimeImport;

  const AssetOptions._({
    required this.root,
    required this.output,
    required this.isIncludingTests,
    required this.isFailingOnUnused,
    required this.cleanMode,
    required this.runtimeImport,
  });

  /// Reads [arguments], each an [AssetOption]: `--root <folder>`,
  /// `--output <file>`, `--import <library>`, `--include-test`, `--fail`,
  /// `--yes`, `--dry-run`.
  ///
  /// The folder and the file are normalized: `./assets/` gives `assets`.
  ///
  /// Throws a [FormatException] on an unknown option, a missing value, or
  /// an `--import` that is not the `package:` URI of a Dart library.
  ///
  /// ```dart
  /// AssetOptions.parse(['--root', 'resources']).root; // resources
  /// ```
  factory AssetOptions.parse(List<String> arguments) {
    var root = defaultRoot;
    var output = defaultOutput;
    var isIncludingTests = false;
    var isFailingOnUnused = false;
    var isConfirmed = false;
    var isDryRun = false;
    String? runtimeImport;
    final remaining = arguments.iterator;
    while (remaining.moveNext()) {
      final flag = remaining.current;
      final option = AssetOption.byFlag(flag) ?? (throw FormatException('Unknown option: $flag.'));
      String valueOf() => remaining.moveNext() ? remaining.current : throw FormatException('$flag needs a value.');
      switch (option) {
        case AssetOption.root:
          root = valueOf();
        case AssetOption.output:
          output = valueOf();
        case AssetOption.import:
          runtimeImport = _libraryOf(valueOf());
        case AssetOption.includeTest:
          isIncludingTests = true;
        case AssetOption.fail:
          isFailingOnUnused = true;
        case AssetOption.yes:
          isConfirmed = true;
        case AssetOption.dryRun:
          isDryRun = true;
      }
    }
    return AssetOptions._(
      root: p.posix.normalize(root),
      output: p.posix.normalize(output),
      isIncludingTests: isIncludingTests,
      isFailingOnUnused: isFailingOnUnused,
      cleanMode: CleanMode.of(isDryRun: isDryRun, isConfirmed: isConfirmed),
      runtimeImport: runtimeImport,
    );
  }

  /// The folders whose Dart code counts as using the assets: `lib`, and
  /// `test` and `integration_test` with `--include-test`.
  List<String> get codeFolders => [
    'lib',
    if (isIncludingTests) ...['test', 'integration_test'],
  ];

  /// [uri], checked to be the `package:` URI of a Dart library.
  ///
  /// Throws a [FormatException] when it is not.
  static String _libraryOf(String uri) {
    final parsed = Uri.tryParse(uri);
    if (parsed != null && parsed.isScheme('package') && parsed.pathSegments.length > 1 && uri.endsWith('.dart')) {
      return uri;
    }
    throw FormatException(
      '--import takes the package: URI of a Dart library, such as '
      'package:fiber_app/fiber_app.dart, not $uri.',
    );
  }
}
