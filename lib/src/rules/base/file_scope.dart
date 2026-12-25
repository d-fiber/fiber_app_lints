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

import 'package:analyzer/analysis_rule/rule_context.dart';

/// The files a rule checks, by where they are in their package.
///
/// A rule about how an app is written leaves its tests alone, and a rule
/// about its screens or its providers only reads `lib/`:
///
/// ```dart
/// FileScope.lib.covers(context); // false in test/ and in bin/
/// FileScope.outsideTests.covers(context); // false in test/ only
/// ```
sealed class FileScope {
  /// The files of `lib/`, tests left out.
  static const FileScope lib = LibFiles();

  /// Every file but the tests.
  static const FileScope outsideTests = FilesOutsideTests();

  /// A scope of files.
  const FileScope();

  /// Whether the file of [context] is checked.
  bool covers(RuleContext context);
}

/// The files of `lib/`, tests left out.
final class LibFiles extends FileScope {
  /// The files of `lib/`.
  const LibFiles();

  @override
  bool covers(RuleContext context) => !context.isInTestDirectory && context.isInLibDir;
}

/// Every file but the tests.
final class FilesOutsideTests extends FileScope {
  /// Every file but the tests.
  const FilesOutsideTests();

  @override
  bool covers(RuleContext context) => !context.isInTestDirectory;
}
