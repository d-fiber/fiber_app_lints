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
import 'package:fiber_app_lints/src/analysis/text/written_text.dart';

/// A warning on the path of an asset written by hand: every asset is read
/// through the generated class `Assets`.
///
/// A file renamed or removed then breaks the build, instead of an empty
/// image at run time, and the editor completes the names.
///
/// Bad, then good:
///
/// ```dart
/// Image.asset('assets/images/empty.png')
///
/// Assets.images.empty.image()
/// ```
///
/// `fiber assets` writes `Assets` from the files of `assets/`. The generated
/// files and the tests are not reported.
final class NoHardcodedAsset extends AnalysisRule {
  /// The diagnostic: `{0}` is the path.
  static const LintCode code = LintCode(
    'no_hardcoded_asset',
    "'{0}' is the path of an asset written by hand.",
    correctionMessage:
        'Run fiber assets, then use Assets.<folder>.<name>, such as '
        'Assets.images.empty.image().',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  NoHardcodedAsset()
    : super(
        name: 'no_hardcoded_asset',
        description: 'An asset is read through the generated class Assets.',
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

/// The start of every path of an asset.
const String _assetsFolder = 'assets/';

/// A `./` or a `/` in front of `assets/`, which Flutter does not load.
final RegExp _leadingFolder = RegExp(r'^(\./|/)+');

/// Reports the literals that break [NoHardcodedAsset].
final class _Visitor extends SimpleAstVisitor<void> {
  final NoHardcodedAsset rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) => _check(node);

  @override
  void visitStringInterpolation(StringInterpolation node) => _check(node);

  @override
  void visitAdjacentStrings(AdjacentStrings node) => _check(node);

  /// Reports [literal] when its text starts with `assets/`, `\` read as
  /// `/`, also behind a `./` or a `/`, which Flutter does not load either. A part of adjacent strings is answered by the whole, and the URI
  /// of an `import`, an `export` or a `part` is a Dart file, not an asset.
  void _check(StringLiteral literal) {
    final parent = literal.parent;
    if (parent is AdjacentStrings ||
        parent is UriBasedDirective ||
        parent is Configuration ||
        (context.currentUnit?.file.path ?? '').endsWith('.g.dart')) {
      return;
    }
    final text = WrittenText.of(literal);
    final path = text.replaceAll(r'\', '/').replaceFirst(_leadingFolder, '');
    if (!path.startsWith(_assetsFolder)) return;
    rule.reportAtNode(literal, arguments: <Object>[text]);
  }
}
