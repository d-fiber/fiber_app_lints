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
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on anything but the view and its constants in the file of a
/// view: `settings_view.dart` holds `SettingsView`, and the constants it
/// is built on, such as `const double _gap = 8;`.
///
/// The widgets the view is built from live in the `widgets/` folder of its
/// feature, one file each, so the file of a view reads as the screen and
/// its parts can be found, tested and reused by their name. Its constants
/// come first, after the imports, as `constants_at_top` asks.
///
/// Bad, then good:
///
/// ```dart
/// // settings/settings_view.dart
/// final class SettingsView extends StatelessWidget { ... }
/// final class _SyncResultTile extends StatelessWidget { ... }
///
/// // settings/settings_view.dart
/// final class SettingsView extends StatelessWidget { ... }
/// // settings/widgets/sync_result_tile.dart
/// final class SyncResultTile extends StatelessWidget { ... }
/// ```
final class OneClassPerView extends AnalysisRule {
  /// The diagnostic: `{0}` is what is declared, `{1}` the file, `{2}` the
  /// name of its own file in `widgets/`.
  static const LintCode code = LintCode(
    'one_class_per_view',
    "'{0}' is declared in {1}, which holds only its view and constants.",
    correctionMessage:
        'Move it to a file of its own in the widgets/ folder of the '
        'feature, such as widgets/{2}.dart.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  OneClassPerView()
    : super(
        name: 'one_class_per_view',
        description:
            'The file of a view declares the view, its constants and nothing '
            'else.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the declarations that break [OneClassPerView].
final class _Visitor extends SimpleAstVisitor<void> {
  final OneClassPerView rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    final library = context.definingUnit.file;
    final isPart = file != null && file.path != library.path;
    final expected = ViewFile.viewNameOf(library.path);
    if (file == null ||
        expected == null ||
        file.shortName.endsWith('.g.dart')) {
      return;
    }
    final view = isPart
        ? null
        : FeatureFolder.declarationOf(unit: node, name: library.shortName);
    for (final declaration in node.declarations) {
      if (identical(declaration, view) ||
          declaration is TopLevelVariableDeclaration) {
        continue;
      }
      final name = _nameOf(declaration);
      rule.reportAtToken(
        name,
        arguments: <Object>[
          name.lexeme,
          library.shortName,
          _fileOf(name.lexeme),
        ],
      );
    }
  }

  /// The name of the file of [name] in `widgets/`: `sync_result_tile` for
  /// `_SyncResultTile`.
  static String _fileOf(String name) => name
      .replaceFirst(RegExp('^_+'), '')
      .replaceAllMapped(
        RegExp('(?<=[a-z0-9])([A-Z])'),
        (match) => '_${match[1]}',
      )
      .toLowerCase();

  static Token _nameOf(CompilationUnitMember declaration) =>
      switch (declaration) {
        ClassDeclaration(:final namePart) => namePart.typeName,
        EnumDeclaration(:final namePart) => namePart.typeName,
        ExtensionTypeDeclaration(:final namePart) => namePart.typeName,
        MixinDeclaration(:final name) => name,
        ExtensionDeclaration(:final name?) => name,
        FunctionDeclaration(:final name) => name,
        TypeAlias(:final name) => name,
        _ => declaration.firstTokenAfterCommentAndMetadata,
      };
}
