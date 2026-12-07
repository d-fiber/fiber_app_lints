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
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/code/code_names.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';
import 'package:path/path.dart' as p;

/// A warning on a provider that no view uses: every provider is created by
/// a view, in a file that ends with `_view.dart`, or removed.
///
/// A view uses the provider when its code names it: a name in a comment
/// or in the text of a string is not a use.
///
/// The rule reads the views of `lib/` when the file of the provider is
/// analyzed. In the editor, a view changed since is seen the next time the
/// provider is opened; `dart analyze` always sees every view.
final class UnusedProvider extends AnalysisRule {
  /// The diagnostic: `{0}` is the provider, `{1}` the file of its view.
  static const LintCode code = LintCode(
    'unused_provider',
    "'{0}' is used by no view.",
    correctionMessage:
        'Create it in its view, {1}: Provider(create: (_) => {0}(), ...), or '
        'remove it.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UnusedProvider()
    : super(
        name: 'unused_provider',
        description: 'Every provider is used by a view.',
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

/// Reports the providers that break [UnusedProvider].
final class _Visitor extends SimpleAstVisitor<void> {
  final UnusedProvider rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    if (file == null) return;
    final providers = ProviderFile.providersOf(node);
    if (providers.isEmpty) return;
    final views = <String>[
      for (final view in _viewsOf(CodeNames.libOf(file.parent)))
        ?CodeNames.read(view),
    ];
    final names = <String, Set<String>>{};
    for (final provider in providers) {
      final written = RegExp('\\b${RegExp.escape(provider.name)}(?![\\w\$])');
      if (views.any(
        (view) =>
            written.hasMatch(view) &&
            (names[view] ??= CodeNames.of(view)).contains(provider.name),
      )) {
        continue;
      }
      rule.reportAtToken(
        provider.declaration.namePart.typeName,
        arguments: <Object>[
          provider.name,
          _viewOf(provider: provider.name, path: file.path),
        ],
      );
    }
  }

  /// The file of the view of [provider], declared in the file at [path]:
  /// `http_settings_view.dart` for `http_settings_provider.dart`, or a name
  /// made from [provider] when its file is neither a provider nor a view.
  static String _viewOf({required String provider, required String path}) {
    final base = FeatureFolder.baseOf(p.basename(path));
    if (base != null) return '$base${ViewFile.suffix}';
    return ViewFile.fileNameOf(provider.replaceFirst(RegExp(r'Provider$'), ''));
  }

  /// The files of [folder] and its folders that end with `_view.dart`.
  static List<File> _viewsOf(Folder folder) {
    final views = <File>[];
    for (final child in folder.getChildren()) {
      if (child is Folder) {
        views.addAll(_viewsOf(child));
      } else if (child is File && ViewFile.isView(child.path)) {
        views.add(child);
      }
    }
    return views;
  }
}
