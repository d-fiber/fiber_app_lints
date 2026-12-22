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
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/strings/location/strings_location.dart';
import 'package:path/path.dart' as p;

/// An error on a file of an app out of its place. Every app has the same
/// `lib/`:
///
/// ```text
/// lib/
///   gen/                          what the generators write
///     theme/                      the theme, which fiber forge generates
///     widgets/                    the widgets, which fiber forge generates
///   src/
///     common/                     what the screens share
///       extensions/               the extensions the screens share
///       strings/strings.csv       the texts
///       widgets/                  the widgets the screens share
///     features/                   one folder for each screen
///   main.dart                     the start, and the app on its router
/// ```
///
/// A view or a provider lives in a folder of `lib/src/features/`, any
/// other file of `lib/` in one of those places, such as a widget two
/// features share in `lib/src/common/widgets/`, and the CSV file of the
/// texts in `lib/src/common/strings/strings.csv`, never anywhere else. Every
/// app is then read the same way, and the commands of Fiber find what they
/// generate from. A CSV file still at
/// `lib/src/common/strings.csv`, where apps kept it before, is reported
/// with the `git mv` that moves it. A package without `lib/main.dart` is
/// not an app, and is not read.
final class AppLayout extends AnalysisRule {
  /// The diagnostic: `{0}` is what is out of place, `{1}` where it goes.
  static const LintCode code = LintCode(
    'app_layout',
    '{0} is out of the layout of the app.',
    correctionMessage: 'Move it to {1}.',
    severity: DiagnosticSeverity.ERROR,
  );

  /// The folder of the screens, from the package.
  static const String features = FeatureFolder.features;

  /// The folder of what the screens share, from the package.
  static const String common = 'lib/src/common';

  /// The folder of the generated files, from the package.
  static const String generated = 'lib/gen';

  /// The folder of the theme, from the package, which fiber forge
  /// generates.
  static const String theme = ThemePart.folder;

  /// The start of the app, from the package.
  static const String main = 'lib/main.dart';

  /// The CSV file of the texts, from the package.
  static const String strings = StringsLocation.path;

  /// Where an app kept the CSV file of the texts before, from the package.
  static const String formerStrings = StringsLocation.formerPath;

  /// Where the CSV file at [formerStrings] goes, with the command that
  /// moves it.
  static const String formerStringsPlace = '$strings, from the app folder: ${StringsLocation.move}';

  /// The folders of a package where a CSV file is looked for.
  static const List<String> _searched = <String>['lib', 'assets'];

  /// The rule, as the plugin registers it.
  AppLayout()
    : super(
        name: 'app_layout',
        description:
            'An app keeps lib/main.dart, lib/gen/, its theme in lib/gen/theme/, '
            'lib/src/common/ and lib/src/features/, and its texts in '
            'lib/src/common/strings/strings.csv.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }

  /// Where the file at [relative], from its package with `/` between its
  /// folders, goes, or `null` when it is in its place.
  static String? placeOf(String relative) {
    final isFeature = FeatureFolder.isFeatureFile(relative);
    if (relative == main || p.posix.isWithin(generated, relative)) return null;
    if (p.posix.isWithin(features, relative)) {
      return isFeature && p.posix.dirname(relative) == features ? '$features/<feature>/' : null;
    }
    if (p.posix.isWithin(common, relative) && !isFeature) return null;
    return isFeature ? '$features/<feature>/' : '$common/ or $features/';
  }

  /// The CSV files of [package] out of [strings], from the package with `/`
  /// between their folders: every CSV file of `lib/`, which holds code, and
  /// the CSV files of `assets/` that are a table of texts, starting with
  /// `group;id`. A file of data, such as `assets/data/products.csv`, is an
  /// asset like any other.
  static List<String> misplacedCsvOf(Folder package) {
    final context = package.provider.pathContext;
    return <String>[
      for (final folder in _searched)
        for (final file in _csvIn(
          folder: package.provider.getFolder(context.join(package.path, folder)),
          seen: <String>{},
        ))
          if (folder == 'lib' || _isTableOfTexts(file))
            context.split(context.relative(file.path, from: package.path)).join('/'),
    ].where((path) => path != strings).toList();
  }

  /// Whether [file] starts with the header of a table of texts,
  /// `group;id`, as `fiber strings` reads it.
  static bool _isTableOfTexts(File file) {
    final String text;
    try {
      text = file.readAsStringSync();
    } on FileSystemException {
      return false;
    }
    final first = text.replaceFirst('\uFEFF', '').split('\n').first.trim().toLowerCase();
    return first == 'group;id' || first.startsWith('group;id;');
  }

  static List<File> _csvIn({required Folder folder, required Set<String> seen}) {
    if (!folder.exists || !seen.add(FeatureFolder.realPathOf(folder))) {
      return const <File>[];
    }
    return <File>[
      for (final child in FeatureFolder.childrenOf(folder))
        if (child is File && child.shortName.toLowerCase().endsWith('.csv'))
          child
        else if (child is Folder)
          ..._csvIn(folder: child, seen: seen),
    ];
  }
}

/// Reports the files that break [AppLayout].
final class _Visitor extends SimpleAstVisitor<void> {
  final AppLayout rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    final package = file == null ? null : FeatureFolder.packageOf(file);
    final relative = file == null ? null : FeatureFolder.pathInPackage(file);
    if (package == null || relative == null || !_isApp(package)) return;
    final first = node.beginToken;
    final isEmpty = first.isEof;
    void report(List<Object> arguments) =>
        rule.reportAtOffset(isEmpty ? 0 : first.offset, isEmpty ? 0 : first.length, arguments: arguments);
    final place = AppLayout.placeOf(relative);
    if (place != null) {
      report(<Object>[relative, place]);
    }
    if (relative != AppLayout.main) return;
    final misplaced = AppLayout.misplacedCsvOf(package);
    if (!_fileOf(package: package, relative: AppLayout.strings).exists &&
        !misplaced.contains(AppLayout.formerStrings)) {
      report(<Object>['The CSV file of the texts', AppLayout.strings]);
    }
    for (final csv in misplaced) {
      report(<Object>[csv, csv == AppLayout.formerStrings ? AppLayout.formerStringsPlace : AppLayout.strings]);
    }
  }

  /// Whether [package] is an app: it starts from `lib/main.dart`. A package
  /// of Dart code shared by apps has a layout of its own.
  static bool _isApp(Folder package) => _fileOf(package: package, relative: AppLayout.main).exists;

  static File _fileOf({required Folder package, required String relative}) =>
      package.provider.getFile(package.provider.pathContext.joinAll(<String>[package.path, ...relative.split('/')]));
}
