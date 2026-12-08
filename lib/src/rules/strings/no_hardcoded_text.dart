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

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/text/displayed_text.dart';
import 'package:fiber_app_lints/src/analysis/text/written_text.dart';

/// A warning on a text shown to the user and written in the code: every
/// text comes from `lib/src/common/strings/strings.csv`, through the
/// generated class `S`, even when the app has one language.
///
/// The texts then live in one file, ready for a second language, and the
/// same words are written once.
///
/// Bad, then good:
///
/// ```dart
/// Text('Tasks')
/// InputDecoration(hintText: 'Search')
///
/// Text(S.tasks.title)
/// InputDecoration(hintText: S.tasks.search)
/// ```
///
/// A text with a value is built in the code around the words of `S`:
/// `'${S.cart.total}: $count'`. Strings without a letter, such as `' • '`,
/// the tests and the generated `*.g.dart` files are not reported.
final class NoHardcodedText extends AnalysisRule {
  /// The diagnostic: `{0}` is the text.
  static const LintCode code = LintCode(
    'no_hardcoded_text',
    "'{0}' is shown to the user but written in the code.",
    correctionMessage:
        'Add a row group;id;text to lib/src/common/strings/strings.csv, run '
        'fiber strings, then use S.<group>.<id>.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  NoHardcodedText()
    : super(
        name: 'no_hardcoded_text',
        description:
            'A text shown to the user comes from '
            'lib/src/common/strings/strings.csv, through the class S.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    final visitor = _Visitor(rule: this, context: context);
    registry
      ..addSimpleStringLiteral(this, visitor)
      ..addStringInterpolation(this, visitor)
      ..addAdjacentStrings(this, visitor);
  }
}

/// The longest text the message repeats whole.
const int _shownLength = 40;

/// Reports the literals that break [NoHardcodedText].
final class _Visitor extends SimpleAstVisitor<void> {
  final NoHardcodedText rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) => _check(node);

  @override
  void visitStringInterpolation(StringInterpolation node) => _check(node);

  @override
  void visitAdjacentStrings(AdjacentStrings node) => _check(node);

  void _check(StringLiteral node) {
    if ((context.currentUnit?.file.path ?? '').endsWith('.g.dart') ||
        !DisplayedText.isDisplayed(node)) {
      return;
    }
    final quoted = WrittenText.of(node);
    rule.reportAtNode(
      node,
      arguments: <Object>[
        if (quoted.length > _shownLength)
          '${quoted.substring(0, _shownLength)}...'
        else
          quoted,
      ],
    );
  }
}
