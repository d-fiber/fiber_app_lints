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
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:path/path.dart' as p;

/// An error on an import, or an export, of a file of `lib/src/` by a file
/// of `lib/gen/` of the same package.
///
/// The code of an app depends one way only: `lib/src/` reads `lib/gen/`,
/// the theme, the widgets, the routes and the strings that the generators
/// write, and `lib/gen/` never reads `lib/src/`. A generated widget that
/// imported a screen, or a theme that imported a helper of the app, would
/// close a cycle between the two folders, and the generators could no
/// longer write `lib/gen/` on their own:
///
/// ```dart
/// // lib/gen/widgets/button/button.g.dart
/// import 'package:app/src/common/extensions/cost_money.dart'; // reported
/// import '../../../src/common/extensions/cost_money.dart'; // reported
///
/// import 'package:app/gen/theme/theme.g.dart'; // fine
/// ```
///
/// A file written by hand in `lib/gen/` is read like a generated one. The
/// libraries of other packages, such as `package:fiber_app/`, are never
/// reported.
final class GenImportsSrc extends AnalysisRule {
  /// The diagnostic: `{0}` is the URI written in the directive.
  static const LintCode code = LintCode(
    'gen_imports_src',
    "'{0}' is a file of lib/src/, which a file of lib/gen/ never reads.",
    correctionMessage:
        'Read only lib/gen/ and other packages from lib/gen/, and move what '
        'both folders need to lib/gen/ or to the design of the project.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The folder of the generated files, from the package.
  static const String generated = 'lib/gen';

  /// The folder of the code written by hand, from the package.
  static const String source = 'lib/src';

  /// The rule, as the plugin registers it.
  GenImportsSrc() : super(name: 'gen_imports_src', description: 'A file of lib/gen/ never imports a file of lib/src/.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    final visitor = _Visitor(rule: this, context: context);
    registry
      ..addImportDirective(this, visitor)
      ..addExportDirective(this, visitor);
  }

  /// Whether [uri], written in the file at [path] of the package [package],
  /// both from the package with `/` between their folders, points to a file
  /// of [source]: `package:<package>/src/...`, or a relative path that
  /// leads into it.
  static bool isSourceUri({required String uri, required String path, required String? package}) {
    final parsed = Uri.tryParse(uri);
    if (parsed == null) return false;
    if (parsed.hasScheme) {
      final segments = parsed.pathSegments;
      return parsed.isScheme('package') && segments.length > 2 && segments.first == package && segments[1] == 'src';
    }
    final target = p.posix.normalize(p.posix.join(p.posix.dirname(path), parsed.path));
    return p.posix.isWithin(source, target);
  }
}

/// Reports the directives that break [GenImportsSrc].
final class _Visitor extends SimpleAstVisitor<void> {
  final GenImportsSrc rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitImportDirective(ImportDirective node) => _check(node);

  @override
  void visitExportDirective(ExportDirective node) => _check(node);

  void _check(NamespaceDirective node) {
    final file = context.currentUnit?.file;
    final path = file == null ? null : FeatureFolder.pathInPackage(file);
    if (path == null || !p.posix.isWithin(GenImportsSrc.generated, path)) return;
    final library = context.libraryElement?.uri;
    final package = library != null && library.isScheme('package') ? library.pathSegments.first : null;
    for (final written in <StringLiteral>[
      node.uri,
      for (final configuration in node.configurations) configuration.uri,
    ]) {
      final uri = written.stringValue;
      if (uri != null && GenImportsSrc.isSourceUri(uri: uri, path: path, package: package)) {
        rule.reportAtNode(written, arguments: <Object>[uri]);
      }
    }
  }
}
