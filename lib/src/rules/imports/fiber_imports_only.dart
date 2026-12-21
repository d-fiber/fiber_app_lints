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
import 'package:fiber_app_lints/src/analysis/project/fiber_app_project.dart';
import 'package:fiber_app_lints/src/rules/imports/family_entry_import.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_of_project_family.dart';

/// A warning on an import of the app that does not go through the entry
/// library of `fiber_app`: the code of an app, in `lib/`, sees Flutter and
/// Fiber only through `package:fiber_app/fiber_app.dart` or, from
/// fiber_app 7, the entry library of its family, such as
/// `package:fiber_app/mobile.dart`.
///
/// Fiber then decides what an app may use: the part of Flutter it exports,
/// and its own runtime. A widget of Flutter that is not there is either not
/// meant for a Fiber app, or missing from Fiber, which is where it is
/// added.
///
/// An app may import:
///
/// - `package:fiber_app/fiber_app.dart`;
/// - the entry libraries of fiber_app 7, `package:fiber_app/mobile.dart`,
///   `package:fiber_app/desktop.dart` and `package:fiber_app/web.dart`, of
///   which `family_entry_import` keeps only the one of the family of the
///   app;
/// - `package:fiber_app/strings.dart`, the same for every family, which the
///   generated strings import;
/// - the theme library of its family, such as
///   `package:fiber_app/theme/mobile.dart`, which
///   `theme_of_project_family` checks;
/// - its own files, by `package:` or by a relative path;
/// - its services, `package:services/services.dart`;
/// - `dart:async`, `dart:collection`, `dart:convert`, `dart:core`,
///   `dart:math` and `dart:typed_data`.
///
/// The message names the library to import instead: the entry library of
/// the family of the app when the file already imports an entry library of
/// fiber_app 7 and the `pubspec.yaml` names the family,
/// `package:fiber_app/fiber_app.dart` otherwise.
///
/// Bad, then good:
///
/// ```dart
/// import 'package:material_ui/material_ui.dart';
///
/// import 'package:fiber_app/mobile.dart';
/// ```
///
/// The generated files, `*.g.dart`, and the tests are not reported.
final class FiberImportsOnly extends AnalysisRule {
  /// The libraries of the SDK an app may import.
  static const Set<String> allowedSdk = <String>{
    'dart:async',
    'dart:collection',
    'dart:convert',
    'dart:core',
    'dart:math',
    'dart:typed_data',
  };

  /// The libraries of other packages an app may import.
  static const Set<String> allowedPackages = <String>{
    'package:fiber_app/desktop.dart',
    'package:fiber_app/fiber_app.dart',
    'package:fiber_app/mobile.dart',
    'package:fiber_app/strings.dart',
    'package:fiber_app/theme/desktop.dart',
    'package:fiber_app/theme/mobile.dart',
    'package:fiber_app/theme/web.dart',
    'package:fiber_app/web.dart',
    'package:services/services.dart',
  };

  /// The library of fiber_app an app imports when it uses no entry library
  /// of a family yet.
  static const String fiberApp = 'package:fiber_app/fiber_app.dart';

  /// The diagnostic: `{0}` is the import and `{1}` the library of
  /// fiber_app to import instead.
  static const LintCode code = LintCode(
    'fiber_imports_only',
    "'{0}' is not imported by a Fiber app.",
    correctionMessage:
        "Import '{1}' instead. When it lacks "
        'what you need, the name is added to Fiber.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  FiberImportsOnly()
    : super(
        name: 'fiber_imports_only',
        description:
            'An app imports Flutter and Fiber only through '
            'the entry library of fiber_app.',
      );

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

  /// Whether an app in the package [own] may import [uri].
  static bool isAllowed({required String uri, required String? own}) {
    if (uri.startsWith('dart:')) return allowedSdk.contains(uri);
    if (!uri.startsWith('package:')) {
      return !(Uri.tryParse(uri)?.hasScheme ?? false);
    }
    return allowedPackages.contains(uri) || (own != null && uri.startsWith('package:$own/'));
  }

  /// The library of fiber_app to import in place of a library an app may
  /// not import, in a package made for [family] whose file imports
  /// [imported].
  ///
  /// It is the entry library of [family] once the file imports any entry
  /// library of a family, which fiber_app 7 brings, and
  /// [fiberApp] otherwise:
  ///
  /// ```dart
  /// FiberImportsOnly.libraryToImport(family: 'mobile', imported: ['package:fiber_app/web.dart']);
  /// // 'package:fiber_app/mobile.dart'
  /// FiberImportsOnly.libraryToImport(family: null, imported: ['package:fiber_app/web.dart']);
  /// // 'package:fiber_app/fiber_app.dart'
  /// ```
  static String libraryToImport({required String? family, required List<String> imported}) {
    final isUsingEntries = imported.any((uri) => FamilyEntryImport.familyOfEntry(uri) != null);
    final isKnown = family != null && ThemeOfProjectFamily.families.contains(family);
    return isUsingEntries && isKnown ? FamilyEntryImport.entryOf(family) : fiberApp;
  }
}

/// Reports the directives that break [FiberImportsOnly].
final class _Visitor extends SimpleAstVisitor<void> {
  final FiberImportsOnly rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitImportDirective(ImportDirective node) => _check(node);

  @override
  void visitExportDirective(ExportDirective node) => _check(node);

  /// Reports the URI of [node], and each URI it takes on a platform, that
  /// an app may not import.
  void _check(NamespaceDirective node) {
    if ((context.currentUnit?.file.path ?? '').endsWith('.g.dart')) return;
    for (final written in <StringLiteral>[
      node.uri,
      for (final configuration in node.configurations) configuration.uri,
    ]) {
      final uri = written.stringValue;
      if (uri != null && !FiberImportsOnly.isAllowed(uri: uri, own: _ownPackage)) {
        rule.reportAtNode(written, arguments: <Object>[uri, _libraryToImport(node)]);
      }
    }
  }

  /// The library of fiber_app the message of a directive of the unit of
  /// [node] names.
  String _libraryToImport(NamespaceDirective node) {
    final unit = node.thisOrAncestorOfType<CompilationUnit>();
    return FiberImportsOnly.libraryToImport(
      family: FiberAppProject.familyOf(context),
      imported: <String>[
        for (final directive in unit?.directives.whereType<NamespaceDirective>() ?? <NamespaceDirective>[])
          ?directive.uri.stringValue,
      ],
    );
  }

  /// The name of the package of the analyzed library, from its
  /// `package:` URI.
  String? get _ownPackage {
    final uri = context.libraryElement?.uri;
    return uri != null && uri.isScheme('package') ? uri.pathSegments.first : null;
  }
}
