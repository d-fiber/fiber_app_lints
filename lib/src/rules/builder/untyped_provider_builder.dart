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

import 'package:fiber_app_lints/src/analysis/types/provider_class.dart';
import 'package:fiber_app_lints/src/analysis/types/provider_declarations.dart';

/// A warning on a `ProviderBuilder`, `ProviderBuilder.child`,
/// `ProviderPaint`, `ProviderOpacity`, `Provider` or `context.read()`
/// written without its notifier type.
///
/// These widgets find their notifier by type. Without one, Dart picks
/// `ChangeNotifier` and the app fails at runtime with "No
/// Provider<ChangeNotifier> found".
///
/// Bad, then good:
///
/// ```dart
/// ProviderBuilder(builder: (p) => Text('$p'));
/// ProviderBuilder<ProviderCounter>(builder: (p) => Text('${p.count}'));
/// ```
final class UntypedProviderBuilder extends AnalysisRule {
  /// The diagnostic: `{0}` is the widget class name.
  static const LintCode code = LintCode(
    'untyped_provider_builder',
    "'{0}' has no type argument and uses a plain ChangeNotifier; the lookup "
        'fails at runtime.',
    correctionMessage: 'Give the type: {0}<ProviderMyView>.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UntypedProviderBuilder()
    : super(
        name: 'untyped_provider_builder',
        description:
            'ProviderBuilder<ChangeNotifier> (type argument not given nor '
            'inferred) is always a mistake.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final visitor = _Visitor(this);
    registry
      ..addInstanceCreationExpression(this, visitor)
      ..addMethodInvocation(this, visitor);
  }
}

/// The widgets that look up a notifier by its type argument.
const _typedWidgets = {
  ProviderClass.providerBuilder,
  ProviderClass.providerPaint,
  ProviderClass.providerOpacity,
  ProviderClass.provider,
};

/// Reports the nodes that break [UntypedProviderBuilder].
final class _Visitor extends SimpleAstVisitor<void> {
  final UntypedProviderBuilder rule;

  _Visitor(this.rule);

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final widget = createdProviderClass(node);
    if (widget == null || !_typedWidgets.contains(widget)) return;
    if (scopeTypeArgument(node)?.element.name == 'ChangeNotifier') {
      rule.reportAtNode(node.constructorName, arguments: [widget.className]);
    }
  }

  /// Reports `context.read()` whose type is neither given nor inferred: it
  /// looks for a `Provider<ChangeNotifier>` too.
  @override
  void visitMethodInvocation(MethodInvocation node) {
    final element = node.methodName.element;
    final extension = element?.enclosingElement;
    if (node.methodName.name != 'read' ||
        extension is! ExtensionElement ||
        !extension.library.uri.toString().startsWith(providerLibraryPrefix)) {
      return;
    }
    final types = node.typeArgumentTypes;
    if (types == null || types.length != 1) return;
    final type = types.single;
    if (type is InterfaceType && type.element.name == 'ChangeNotifier') {
      rule.reportAtNode(node.methodName, arguments: ['read']);
    }
  }
}
