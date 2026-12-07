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

/// How a command of assets ends, as the exit code the shell reads.
///
/// The codes follow the BSD `sysexits.h` convention, so a CI script can
/// tell a wrong command line from a missing folder. An `AssetsException`
/// gives the exit code of the command it stops through its `exit`.
///
/// ```dart
/// exitCode = CommandExit.usage.code; // 64
/// ```
enum CommandExit {
  /// The command did what it was asked.
  success(0),

  /// `unused --fail` found assets nothing uses.
  unusedFound(1),

  /// The command line is wrong: an unknown option or a missing value.
  usage(64),

  /// The assets cannot be named: a folder has the name of a group of files
  /// next to it (`images/logo/` and `images/logo.png`, `images/logo.svg`),
  /// or two files or folders ask for the same getter (`logo_dark.png` and
  /// `logo-dark.png`).
  nameConflict(65),

  /// The assets folder or the pubspec cannot be found, or a Dart file of
  /// the app cannot be read.
  noInput(66),

  /// A file cannot be written or deleted.
  cannotWrite(73),

  /// The project is not one the command can change safely: an invalid
  /// pubspec, an assets folder outside the app or holding code, an output
  /// that is not a generated Dart file, or a symbolic link loop.
  invalidProject(78);

  /// The exit code of the process, from 0 to 78.
  final int code;

  const CommandExit(this.code);
}
