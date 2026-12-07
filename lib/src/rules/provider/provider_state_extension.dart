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
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:path/path.dart' as p;

/// A warning on an extension of a state that is misnamed, above its
/// provider, outside the file of its provider, or a second one without a
/// name.
///
/// The computations of a state live at the bottom of the file of its
/// provider, in two extensions at most: one without a name, private to the
/// file, for the provider, and `<State>Extension` for the view.
///
/// Good:
///
/// ```dart
/// final class CounterState {
///   int count = 0;
///   int step = 1;
/// }
///
/// final class CounterProvider extends ProviderNotifier<CounterState> {}
///
/// extension on CounterState {
///   int get next => count + step;
/// }
///
/// extension CounterStateExtension on CounterState {
///   bool get isEmpty => count == 0;
/// }
/// ```
final class ProviderStateExtension extends AnalysisRule {
  /// The diagnostic: `{0}` is what is wrong, `{1}` how to fix it.
  static const LintCode code = LintCode(
    'provider_state_extension',
    '{0}',
    correctionMessage: '{1}',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ProviderStateExtension()
    : super(
        name: 'provider_state_extension',
        description:
            'The extensions of a state sit at the bottom of the file of its '
            'provider, unnamed or named <State>Extension.',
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

/// Reports the extensions that break [ProviderStateExtension].
final class _Visitor extends SimpleAstVisitor<void> {
  final ProviderStateExtension rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    for (final provider in ProviderFile.providersOf(node)) {
      final state = provider.stateIn(node);
      if (state == null) continue;
      final bottom = provider.declaration.end > state.end
          ? provider.declaration.end
          : state.end;
      var hasUnnamed = false;
      for (final member in node.declarations) {
        if (member is ExtensionDeclaration &&
            member.declaredFragment?.element.extendedType.element ==
                provider.state.element) {
          _check(
            extension: member,
            provider: provider,
            bottom: bottom,
            isSecondUnnamed: member.name == null && hasUnnamed,
          );
          hasUnnamed = hasUnnamed || member.name == null;
        }
      }
    }
    final path = context.currentUnit?.file.path;
    for (final member in node.declarations) {
      if (member is ExtensionDeclaration && path != null) {
        _checkFile(extension: member, path: path);
      }
    }
  }

  void _check({
    required ExtensionDeclaration extension,
    required ProviderDeclaration provider,
    required int bottom,
    required bool isSecondUnnamed,
  }) {
    final state = provider.stateName;
    final name = extension.name;
    if (name != null && name.lexeme != '${state}Extension') {
      rule.reportAtToken(
        name,
        arguments: <Object>[
          "'${name.lexeme}' extends $state under another name.",
          'Name it ${state}Extension for the view, or leave it without a name for the provider alone.',
        ],
      );
    }
    if (isSecondUnnamed) {
      rule.reportAtToken(
        extension.extensionKeyword,
        arguments: <Object>[
          'A second extension without a name extends $state.',
          'Move its members into the first one.',
        ],
      );
    }
    if (extension.offset < bottom) {
      rule.reportAtToken(
        name ?? extension.extensionKeyword,
        arguments: <Object>[
          'This extension of $state sits above ${provider.name}.',
          'Move it to the bottom of the file, after ${provider.name}.',
        ],
      );
    }
  }

  /// Reports [extension] when it extends the state of a provider declared
  /// in a file other than [path].
  void _checkFile({
    required ExtensionDeclaration extension,
    required String path,
  }) {
    final extended = extension.declaredFragment?.element.extendedType;
    if (extended is! InterfaceType ||
        ProviderFile.isFramework(extended.element)) {
      return;
    }
    final state = extended.element;
    for (final provider in state.library.classes) {
      final file = provider.firstFragment.libraryFragment.source.fullName;
      if (file == path || !_holds(provider: provider, state: state)) continue;
      rule.reportAtToken(
        extension.name ?? extension.extensionKeyword,
        arguments: <Object>[
          'This extension of ${state.name} sits outside the file of ${provider.name}.',
          'Move it to the bottom of ${p.basename(file)}, after ${provider.name}.',
        ],
      );
      return;
    }
  }

  /// Whether [provider] is a provider whose state is [state].
  static bool _holds({
    required ClassElement provider,
    required InterfaceElement state,
  }) =>
      ProviderFile.isProvider(provider) &&
      provider.allSupertypes.any(
        (type) =>
            type.element.name == 'ProviderNotifier' &&
            ProviderFile.isFramework(type.element) &&
            type.typeArguments.firstOrNull?.element == state,
      );
}
