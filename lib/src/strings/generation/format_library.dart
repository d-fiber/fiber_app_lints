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

/// The library through which a generated file reaches `TaggedLanguage`, the
/// interface of `format` that lets `Format.languageOf(Language.fr)` take the
/// generated `Language`.
///
/// It depends on what the package of the generated file depends on, so the
/// file always compiles: `fiber_app` re-exports `format`, `fiber_format` is
/// `format` itself, and without either, `Language` implements nothing.
///
/// ```dart
/// FormatLibrary.ofDependencies(['flutter', 'fiber_app']); // FormatLibrary.fiberApp
/// FormatLibrary.ofDependencies(['flutter']);              // FormatLibrary.none
/// ```
enum FormatLibrary {
  /// The package depends on `fiber_app`, which re-exports `format`.
  fiberApp(package: 'fiber_app', uri: 'package:fiber_app/fiber_app.dart'),

  /// The package depends on `fiber_format` itself.
  fiberFormat(package: 'fiber_format', uri: 'package:fiber_format/format.dart'),

  /// The package sees no `format`: `Language` implements nothing.
  none(package: '', uri: '');

  /// The name of the package to depend on, as a pubspec writes it.
  final String package;

  /// The library the generated file imports, empty for [none].
  final String uri;

  const FormatLibrary({required this.package, required this.uri});

  /// The library a package reaches `format` through, given the names of
  /// its [dependencies]: `fiber_app` first, since an app built on it
  /// depends on nothing else.
  static FormatLibrary ofDependencies(Iterable<String> dependencies) {
    final names = dependencies.toSet();
    for (final library in values) {
      if (names.contains(library.package)) return library;
    }
    return none;
  }
}
