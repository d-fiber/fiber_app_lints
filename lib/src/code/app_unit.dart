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

import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:fiber_app_lints/src/code/code_change.dart';
import 'package:fiber_app_lints/src/code/use_key.dart';
import 'package:path/path.dart' as p;

/// A resolved file of the app, with the declarations its code names.
final class AppUnit {
  /// The file as the analyzer resolved it.
  final ResolvedUnitResult result;

  /// Its path from the root of the app, with `/`.
  final String path;

  /// The path of its library, the file that holds its `part` directives.
  final String library;

  /// The keys of the declarations its code names.
  final Set<String> names;

  /// The file of [result], in the app at [root].
  AppUnit({required this.result, required String root})
    : path = inPackage(path: result.path, root: root),
      library = inPackage(path: result.libraryElement.firstFragment.source.fullName, root: root),
      names = (UseKeys()..read(result.unit)).keys;

  /// Whether it is a file of `test/`.
  bool get isTest => path.startsWith('test/');

  /// The line of [offset], from 1.
  int lineOf(int offset) => result.lineInfo.getLocation(offset).lineNumber;

  /// The path [path] from [root], with `/`.
  static String inPackage({required String path, required String root}) =>
      p.posix.joinAll(p.split(p.relative(path, from: root)));

  /// The removal of [range] from the file.
  CodeChange deletion(SourceRange range) =>
      CodeChange(path: result.path, offset: range.offset, length: range.length, replacement: '');
}
