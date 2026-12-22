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
import 'package:fiber_app_lints/src/analysis/code/generated_file.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/project/fiber_app_project.dart';

/// An error on an import of the entry library of another family of devices
/// than the one the app is made for.
///
/// An app reaches Fiber through the entry library of its
/// family: `package:fiber_app/mobile.dart`, `package:fiber_app/desktop.dart`
/// or `package:fiber_app/web.dart`. Each exports what every app uses, plus
/// the root widget of its family, `App`, `Desktop` or `Web`, and the theme
/// of its family. A Fiber app is made for one family, which `fiber create`
/// writes in the `pubspec.yaml` of the app, so importing the entry library
/// of another family would bring the root widget and the fonts and sizes of
/// other devices. With this rule, a mobile app cannot use `Desktop` or
/// `Web`: only their entry libraries export them.
///
/// Bad, then good, in an app whose `pubspec.yaml` holds
/// `fiber: family: mobile`:
///
/// ```dart
/// import 'package:fiber_app/desktop.dart';
///
/// import 'package:fiber_app/mobile.dart';
/// ```
///
/// A file that imports two different entry libraries always imports one of
/// another family, which is reported; the quick fix then removes it, and
/// otherwise writes the entry library of the family of the app in its
/// place.
///
/// An app whose `pubspec.yaml` names no family, or a family Fiber does not
/// know, such as `Mobile`, is not reported: `fiber doctor` reports it, with
/// the families to pick from. Only `lib/` is read: the tests, `bin/`,
/// `tool/` and the generated files, those of `lib/gen/` included, are not
/// reported.
final class FamilyEntryImport extends AnalysisRule {
  /// The families of devices a Fiber app is made for, each with its entry
  /// library.
  static const List<String> families = <String>['mobile', 'desktop', 'web'];

  /// The diagnostic: `{0}` is the import, `{1}` the family of its library
  /// and `{2}` the family of the app.
  static const LintCode code = LintCode(
    'family_entry_import',
    "'{0}' is the entry library of the {1} apps, and this app is made for {2}.",
    correctionMessage:
        "Import 'package:fiber_app/{2}.dart' alone, the entry library of the family written under "
        'fiber: family: in pubspec.yaml.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The rule, as the plugin registers it.
  FamilyEntryImport()
    : super(
        name: 'family_entry_import',
        description: 'An app imports only the fiber_app entry library of the family it is made for.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    final family = FiberAppProject.familyOf(context);
    if (family == null || !families.contains(family)) return;
    final visitor = _Visitor(rule: this, context: context, family: family);
    registry
      ..addImportDirective(this, visitor)
      ..addExportDirective(this, visitor);
  }

  /// The entry library of [family], such as `package:fiber_app/mobile.dart`
  /// for `mobile`.
  static String entryOf(String family) => 'package:fiber_app/$family.dart';

  /// The family whose entry library [uri] is, such as `desktop` for
  /// `package:fiber_app/desktop.dart`, or null when it is no entry library.
  static String? familyOfEntry(String uri) {
    for (final family in families) {
      if (uri == entryOf(family)) return family;
    }
    return null;
  }
}

/// Reports the directives that break [FamilyEntryImport].
final class _Visitor extends SimpleAstVisitor<void> {
  final FamilyEntryImport rule;
  final RuleContext context;
  final String family;

  _Visitor({required this.rule, required this.context, required this.family});

  @override
  void visitImportDirective(ImportDirective node) => _check(node);

  @override
  void visitExportDirective(ExportDirective node) => _check(node);

  void _check(NamespaceDirective node) {
    final file = context.currentUnit?.file;
    if (file == null || isGeneratedPath(FeatureFolder.pathInPackage(file) ?? file.path)) return;
    for (final written in <StringLiteral>[
      node.uri,
      for (final configuration in node.configurations) configuration.uri,
    ]) {
      final uri = written.stringValue;
      final other = uri == null ? null : FamilyEntryImport.familyOfEntry(uri);
      if (uri != null && other != null && other != family) {
        rule.reportAtNode(written, arguments: <Object>[uri, other, family]);
      }
    }
  }
}
