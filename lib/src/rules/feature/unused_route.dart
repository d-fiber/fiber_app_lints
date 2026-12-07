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
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/code/code_names.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';
import 'package:fiber_app_lints/src/rules/feature/app_layout.dart';
import 'package:fiber_app_lints/src/rules/feature/navigator_view_annotation.dart';
import 'package:path/path.dart' as p;

/// A warning on a view that no file of `lib/` opens: a screen nobody can
/// reach is code read, kept up to date and tested for nothing.
///
/// A view is opened through its route, which the folders of the view
/// name: `features/tasks/add_task/add_task_view.dart` is
/// `context.navigator.tasks.addTask()`.
///
/// ```dart
/// // lib/src/features/tasks/tasks/tasks_provider.dart
/// void openAddTask(BuildContext context) => context.navigator.tasks.addTask();
/// ```
///
/// A call through `replace` or `reset` counts, and so does its location,
/// `AppLocations.tasks.addTask`, used by a redirect. The view the app
/// starts on, `@NavigatorView(initial: true)`, is never reported. A route
/// written in a comment or in a string is not a use, and neither is the
/// generated `lib/gen/app_routes.g.dart`.
///
/// The rule reads the files of `lib/` when the view is analyzed. In the
/// editor, a file changed since is seen the next time the view is opened;
/// `dart analyze` always sees every file.
final class UnusedRoute extends AnalysisRule {
  /// The diagnostic: `{0}` is the view, `{1}` its route.
  static const LintCode code = LintCode(
    'unused_route',
    "'{0}' is never opened: no file of lib/ navigates to {1}.",
    correctionMessage:
        'Open it from a provider, or remove the view and its provider if '
        'the screen is no longer needed.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UnusedRoute()
    : super(
        name: 'unused_route',
        description: 'Every view is opened by a file of lib/.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addClassDeclaration(this, _Visitor(rule: this, context: context));
  }

  /// The members of `context.navigator` that open the view [name] of the
  /// file [path], from `lib/src/features/`: `[tasks, addTask]` for
  /// `addTask` in `tasks/add_task/add_task_view.dart`, and `[settings]`
  /// for `settings` in `settings/settings_view.dart`, the main view of its
  /// folder.
  static List<String> routeOf({required String path, required String name}) {
    final folders = p.posix
        .split(
          p.posix.dirname(p.posix.relative(path, from: FeatureFolder.features)),
        )
        .where((folder) => folder != '.')
        .map(_camelCase)
        .toList();
    final isMain = folders.isNotEmpty && folders.last == name;
    return <String>[...folders, if (!isMain) name];
  }

  static String _camelCase(String folder) {
    final words = folder.split('_').where((word) => word.isNotEmpty).toList();
    return <String>[
      if (words.isNotEmpty) words.first,
      for (final word in words.skip(1))
        '${word[0].toUpperCase()}${word.substring(1)}',
    ].join();
  }
}

/// Reports the views that break [UnusedRoute].
final class _Visitor extends SimpleAstVisitor<void> {
  final UnusedRoute rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final file = context.currentUnit?.file;
    final path = file == null ? null : FeatureFolder.pathInPackage(file);
    final name = node.namePart.typeName;
    if (file == null ||
        path == null ||
        !p.posix.isWithin(FeatureFolder.features, path) ||
        !ViewFile.isView(path) ||
        name.lexeme != ViewFile.viewNameOf(file.path)) {
      return;
    }
    final annotation = node.metadata
        .where(NavigatorViewAnnotation.isNavigatorView)
        .firstOrNull;
    final arguments = annotation?.arguments?.arguments;
    if (arguments == null || _isInitial(arguments)) return;
    final routeName = _nameIn(arguments);
    if (routeName == null) return;
    final route = UnusedRoute.routeOf(path: path, name: routeName);
    final opened = RegExp(
      r'\b(?:navigator(?: \. (?:replace|reset))?|AppLocations)'
      '${route.map((member) => ' \\. ${RegExp.escape(member)}').join()}'
      r'(?![\w$])',
    );
    final package = FeatureFolder.packageOf(file);
    if (package == null) return;
    final lib = CodeNames.libOf(file.parent);
    final generated = p.posix.join(AppLayout.generated, '');
    for (final other in _dartFilesOf(lib)) {
      if (other.path == file.path) continue;
      final inPackage = FeatureFolder.pathInPackage(other);
      if (inPackage == null || inPackage.startsWith(generated)) continue;
      final code = CodeNames.read(other);
      if (code == null || !code.contains(route.last)) continue;
      if (opened.hasMatch(_tokensOf(code))) return;
    }
    rule.reportAtToken(
      name,
      arguments: <Object>[name.lexeme, 'context.navigator.${route.join('.')}'],
    );
  }

  /// Whether [arguments] hold `initial: true`.
  static bool _isInitial(NodeList<Argument> arguments) => arguments.any(
    (argument) =>
        argument is NamedArgument &&
        argument.name.lexeme == 'initial' &&
        argument.argumentExpression is BooleanLiteral &&
        (argument.argumentExpression as BooleanLiteral).value,
  );

  /// The text of `name:` in [arguments].
  static String? _nameIn(NodeList<Argument> arguments) {
    for (final argument in arguments) {
      if (argument is NamedArgument && argument.name.lexeme == 'name') {
        final value = argument.argumentExpression;
        if (value is SimpleStringLiteral) return value.value;
      }
    }
    return null;
  }

  /// The tokens of [code] joined by a space, its comments left out and
  /// each string written `''`, so a route in a comment or a text is not a
  /// use: `context.navigator.tasks()` is `context . navigator . tasks ( )`.
  static String _tokensOf(String code) {
    final unit = parseString(content: code, throwIfDiagnostics: false).unit;
    final lexemes = <String>[];
    for (
      var token = unit.beginToken;
      !token.isEof;
      token = token.next ?? unit.endToken
    ) {
      lexemes.add(token.type == TokenType.STRING ? "''" : token.lexeme);
    }
    return lexemes.join(' ');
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
