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
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:path/path.dart' as p;

/// A warning on an extension the app shares, declared outside
/// `lib/src/common/extensions/`.
///
/// An extension with a public name can be used by every file of the app.
/// Left in the first file that needed it, it is not found by the next
/// screen, which writes its own `toMoney()` again. Kept in one folder, the
/// extensions of the app are read in one place:
///
/// ```text
/// lib/src/common/extensions/cost_money.dart
///   extension CostMoneyExtension on Cost { Money toMoney() => ... }
/// ```
///
/// The files of the folder take the names the app chooses, and may sit in
/// folders of their own. Some extensions stay where they are:
///
/// - an extension without a name, or with a private name such as
///   `_TaskTitle`: only its file can use it, so it shares nothing;
/// - an extension of the state of a provider, such as
///   `CounterStateExtension`: `provider_state_extension` keeps it at the
///   bottom of the file of its provider, for its view;
/// - the generated files, in `lib/gen/` or ending with `.g.dart`;
/// - the tests, and a package without `lib/main.dart`, which is not an app.
final class ExtensionInCommonExtensions extends AnalysisRule {
  /// The diagnostic: `{0}` is the name of the extension.
  static const LintCode code = LintCode(
    'extension_in_common_extensions',
    "The extension '{0}' is shared from outside lib/src/common/extensions/.",
    correctionMessage:
        'Declare the extensions the app shares in '
        'lib/src/common/extensions/: move {0} to lib/src/common/extensions/.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The folder of the extensions the app shares, from the package.
  static const String folder = 'lib/src/common/extensions';

  /// The folder of the generated files, from the package.
  static const String _generated = 'lib/gen';

  /// The start of an app, from the package.
  static const String _main = 'lib/main.dart';

  /// The rule, as the plugin registers it.
  ExtensionInCommonExtensions()
    : super(
        name: 'extension_in_common_extensions',
        description:
            'The extensions an app shares live in lib/src/common/extensions/.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addExtensionDeclaration(
      this,
      _Visitor(rule: this, context: context),
    );
  }

  /// Whether the file at [path], from [package], may share an extension:
  /// a file of an app, neither generated nor in [folder] already.
  static bool _isChecked({required Folder package, required String path}) =>
      _isApp(package) &&
      !p.posix.isWithin(folder, path) &&
      !p.posix.isWithin(_generated, path) &&
      !path.endsWith('.g.dart');

  /// Whether [package] is an app: it starts from `lib/main.dart`.
  static bool _isApp(Folder package) => package.provider
      .getFile(
        package.provider.pathContext.joinAll(<String>[
          package.path,
          ..._main.split('/'),
        ]),
      )
      .exists;
}

/// Reports the extensions that break [ExtensionInCommonExtensions].
final class _Visitor extends SimpleAstVisitor<void> {
  final ExtensionInCommonExtensions rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitExtensionDeclaration(ExtensionDeclaration node) {
    final name = node.name;
    if (name == null || name.lexeme.startsWith('_')) return;
    final file = context.currentUnit?.file;
    final package = file == null ? null : FeatureFolder.packageOf(file);
    final path = file == null ? null : FeatureFolder.pathInPackage(file);
    if (package == null ||
        path == null ||
        !ExtensionInCommonExtensions._isChecked(package: package, path: path)) {
      return;
    }
    final extended = node.declaredFragment?.element.extendedType;
    if (extended is InterfaceType && _isProviderState(extended.element)) {
      return;
    }
    rule.reportAtToken(name, arguments: <Object>[name.lexeme]);
  }

  /// Whether [type] is the state of a provider of its library, whose
  /// extensions `provider_state_extension` places.
  static bool _isProviderState(InterfaceElement type) =>
      !ProviderFile.isFramework(type) &&
      type.library.classes.any(
        (provider) =>
            ProviderFile.isProvider(provider) &&
            provider.allSupertypes.any(
              (supertype) =>
                  supertype.element.name == 'ProviderNotifier' &&
                  ProviderFile.isFramework(supertype.element) &&
                  supertype.typeArguments.firstOrNull?.element == type,
            ),
      );
}
