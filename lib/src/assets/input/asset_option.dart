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

/// An option of the commands of assets.
///
/// Every command reads every option, so a CI script can pass the same
/// `--root` and `--output` to all three, but the usage line of a command
/// lists only the ones it uses, written by [usageOf]:
///
/// ```dart
/// AssetOption.usageOf(const [AssetOption.root, AssetOption.fail]); // [--root <folder>] [--fail]
/// ```
enum AssetOption {
  /// `--root <folder>`: the folder of the assets, `assets` by default.
  root(flag: '--root', valueName: '<folder>'),

  /// `--output <file.dart>`: the generated file,
  /// `lib/gen/app/assets.g.dart` by default.
  output(flag: '--output', valueName: '<file.dart>'),

  /// `--import <library>`: the library the generated file imports the
  /// typed assets from, chosen from the pubspec by default.
  import(flag: '--import', valueName: '<library>'),

  /// `--include-test`: the tests also count as users of the assets.
  includeTest(flag: '--include-test'),

  /// `--fail`: `unused` exits with 1 when it finds an unused asset, for CI.
  fail(flag: '--fail'),

  /// `--dry-run`: `clean` only lists what it would delete, even with
  /// `--yes`.
  dryRun(flag: '--dry-run'),

  /// `--yes`: `clean` deletes without asking, for CI.
  yes(flag: '--yes');

  /// What the command line writes: `--root`.
  final String flag;

  /// What the usage line writes after [flag] for its value, `<folder>`, or
  /// `null` for an option without value.
  final String? valueName;

  /// Every option, by its [flag].
  static final Map<String, AssetOption> _byFlag = {for (final option in values) option.flag: option};

  /// The option written [flag], followed by its [valueName] when it takes
  /// one.
  const AssetOption({required this.flag, this.valueName});

  /// Whether the next argument is the value of this option.
  bool get isTakingValue => valueName != null;

  /// How the usage line shows this option: `[--root <folder>]`.
  String get usage => ['[$flag', if (valueName case final value?) ' $value', ']'].join();

  /// The option written [flag] on the command line, or `null` when no
  /// option is written so.
  static AssetOption? byFlag(String flag) => _byFlag[flag];

  /// How the usage line shows [options], in their order:
  /// `[--root <folder>] [--fail]`.
  static String usageOf(List<AssetOption> options) => options.map((option) => option.usage).toList().join(' ');
}
