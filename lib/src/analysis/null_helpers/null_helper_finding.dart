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

import 'package:analyzer/dart/ast/ast.dart';
import 'package:fiber_app_lints/src/analysis/null_helpers/null_helper_collector.dart';
import 'package:fiber_app_lints/src/analysis/null_helpers/null_helper_kind.dart';
import 'package:fiber_app_lints/src/analysis/null_helpers/visible_helpers.dart';

/// Code of a file that a helper of fiber_app for values that may be `null`
/// writes shorter, with the text that replaces it.
final class NullHelperFinding {
  /// The library the helpers are declared in.
  static const String library = 'package:fiber_app/';

  /// The helpers that a value which cannot be `null` does not need, with
  /// what replaces them.
  static const Map<String, String> unnecessary = <String, String>{
    'orEmpty': '',
    'orZero': '',
    'isNullOrEmpty': '.isEmpty',
    'isNotNullOrEmpty': '.isNotEmpty',
    'isNullOrBlank': '.isBlank',
    'isNotNullOrBlank': '.isNotBlank',
  };

  /// The helpers of fiber_app for values that may be `null`.
  static const List<String> helpers = <String>[
    'orEmpty',
    'orZero',
    'isNullOrEmpty',
    'isNotNullOrEmpty',
    'isNullOrBlank',
    'isNotNullOrBlank',
    'orIfBlank',
    'nullIfBlank',
  ];

  /// The rule the finding belongs to.
  final NullHelperKind kind;

  /// Where the replaced code starts.
  final int offset;

  /// How long the replaced code is.
  final int length;

  /// The code that replaces it.
  final String replacement;

  /// The code as it is written.
  final String written;

  /// A finding of [kind] for [written] at [offset], replaced by
  /// [replacement].
  const NullHelperFinding({
    required this.kind,
    required this.offset,
    required this.length,
    required this.replacement,
    required this.written,
  });

  /// Every finding of [unit], in the order of the code.
  static List<NullHelperFinding> inUnit(CompilationUnit unit) {
    final fragment = unit.declaredFragment;
    if (fragment == null) return const <NullHelperFinding>[];
    final collector = NullHelperCollector(VisibleHelpers(fragment));
    unit.accept(collector);
    return collector.findings;
  }

  /// The finding of [kind] in [unit] at [offset] for [length], if any.
  static NullHelperFinding? at({
    required CompilationUnit unit,
    required NullHelperKind kind,
    required int offset,
    required int length,
  }) {
    for (final finding in inUnit(unit)) {
      if (finding.kind == kind && finding.offset == offset && finding.length == length) return finding;
    }
    return null;
  }
}
