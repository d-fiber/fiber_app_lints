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
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/assets/errors/assets_exception.dart';
import 'package:fiber_app_lints/src/assets/input/asset_options.dart';
import 'package:fiber_app_lints/src/assets/pubspec/reading/pubspec_texts.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_member.dart';
import 'package:fiber_app_lints/src/assets/tree/reading/asset_tree_reader.dart';
import 'package:fiber_app_lints/src/assets/usage/asset_usages.dart';

/// A warning on an asset of the `assets/` folder of the app that no file
/// of `lib/` uses.
///
/// An asset nobody shows still ships in every build and makes the app
/// heavier. The analyzer reads Dart files only, so the warning shows on
/// `lib/main.dart`, one for each unused asset, with its path:
///
/// ```text
/// assets/images/old_logo.png   <- Assets.images.oldLogo, read nowhere
/// ```
///
/// An asset is used the way `fiber assets unused` sees it: its getter of
/// `Assets` is read (`Assets.images.logo`, or its folder as a whole), its
/// path is written (`'assets/images/logo.png'`, or the start of a path
/// built with a value), or `pubspec.yaml` names it, as a font does.
/// `fiber assets clean` deletes them all and writes `lib/gen/assets.g.dart`
/// again.
final class UnusedAsset extends AnalysisRule {
  /// The diagnostic: `{0}` is the path of the asset.
  static const LintCode code = LintCode(
    'unused_asset',
    '{0} is used by no file of lib/.',
    correctionMessage:
        'Delete it with fiber assets clean, or use it through Assets.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// Reads the assets folder of the app at `package`, or returns `null`
  /// when it has none. The tests give one of their own.
  static AssetFolder? Function(String package) readTree = _readTree;

  /// The rule, as the plugin registers it.
  UnusedAsset()
    : super(
        name: 'unused_asset',
        description: 'Every asset of the app is used by the code.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }

  static AssetFolder? _readTree(String package) {
    try {
      return readAssetTree(project: package, root: AssetOptions.defaultRoot);
    } on AssetsException {
      return null;
    }
  }
}

/// Reports the assets that break [UnusedAsset], on `lib/main.dart`.
final class _Visitor extends SimpleAstVisitor<void> {
  final UnusedAsset rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    if (file == null || FeatureFolder.pathInPackage(file) != 'lib/main.dart') {
      return;
    }
    final package = FeatureFolder.packageOf(file);
    if (package == null) return;
    final tree = UnusedAsset.readTree(package.path);
    if (tree == null) return;
    final usages = AssetUsages();
    final lib = package.getFolder('lib');
    final generated = package.provider.pathContext.join(
      package.path,
      AssetOptions.defaultOutput,
    );
    for (final dart in _dartFilesOf(lib)) {
      if (dart.path == generated) continue;
      final code = _read(dart);
      if (code != null) {
        usages.addSource(code);
      }
    }
    final pubspec = _read(package.getFile('pubspec.yaml'));
    if (pubspec != null) {
      usages.addTexts(pubspecTexts(pubspec));
    }
    final at = node.directives.firstOrNull ?? node.declarations.firstOrNull;
    for (final asset in usages.unusedIn(tree)) {
      rule.reportAtOffset(
        at?.offset ?? 0,
        at?.length ?? 0,
        arguments: <Object>[asset.path.toString()],
      );
    }
  }

  /// The text of [file], or `null` when it cannot be read.
  static String? _read(File file) {
    try {
      return file.readAsStringSync();
    } on FileSystemException {
      return null;
    }
  }

  /// The Dart files of [folder] and its folders.
  static List<File> _dartFilesOf(Folder folder) {
    final files = <File>[];
    final seen = <String>{};
    void visit(Folder current) {
      if (!seen.add(FeatureFolder.realPathOf(current))) return;
      for (final child in FeatureFolder.childrenOf(current)) {
        if (child is Folder) {
          visit(child);
        } else if (child is File && child.path.endsWith('.dart')) {
          files.add(child);
        }
      }
    }

    visit(folder);
    return files;
  }
}
