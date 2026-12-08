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

/// Where an app keeps the CSV file of its texts, from the app folder:
/// `lib/src/common/strings/strings.csv`, in a folder of its own among what
/// the screens share.
///
/// The lints of the app and the commands of `fiber_app` read it there. A
/// CSV file still at [formerPath], where apps kept it before, is never
/// read: each of them stops and says to run [move].
///
/// ```dart
/// StringsLocation.path; // lib/src/common/strings/strings.csv
/// StringsLocation.move; // mkdir -p lib/src/common/strings && git mv ...
/// ```
abstract final class StringsLocation {
  /// The CSV file of the texts.
  static const String path = 'lib/src/common/strings/strings.csv';

  /// Where apps kept the CSV file of the texts before.
  static const String formerPath = 'lib/src/common/strings.csv';

  /// The command, run from the app folder, that moves the CSV file from
  /// [formerPath] to [path] and keeps its history in git.
  static const String move =
      'mkdir -p lib/src/common/strings && git mv $formerPath $path';

  /// What a tool says when the CSV file is still at [formerPath].
  static const String formerMessage =
      '$formerPath is the former place of the texts of an app and is no '
      'longer read: move it from the app folder with $move';
}
