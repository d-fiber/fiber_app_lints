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

import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/null_helpers/null_helper_finding.dart';
import 'package:fiber_app_lints/src/rules/null_helpers/null_helper_rule.dart';

/// A warning on a text or a list that may be `null` checked for `null` and
/// then for emptiness: `isNullOrEmpty` and `isNotNullOrEmpty` say it at
/// once.
///
/// Bad, then good:
///
/// ```dart
/// if (note == null || note.isEmpty) return;
/// final hasTags = tags != null && tags.isNotEmpty;
/// final isMissing = task?.note?.isEmpty ?? true;
///
/// if (note.isNullOrEmpty) return;
/// final hasTags = tags.isNotNullOrEmpty;
/// ```
///
/// The check stays when the code after it reads the value as one that
/// cannot be `null`: `isNullOrEmpty` does not tell Dart that it is not.
final class UseNullOrEmptyCheck extends NullHelperRule {
  /// The diagnostic: `{0}` is the code as written, `{1}` the code that
  /// replaces it.
  static const LintCode code = LintCode(
    'use_null_or_empty_check',
    "'{0}' checks for null and empty by hand.",
    correctionMessage: "Write '{1}'.",
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UseNullOrEmptyCheck()
    : super(
        name: 'use_null_or_empty_check',
        description: 'A text or a list that may be null is checked for emptiness with isNullOrEmpty.',
        kind: NullHelperKind.emptyCheck,
      );

  @override
  LintCode get diagnosticCode => code;
}
