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
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';

/// A warning on a parameter that holds a provider and is named other than
/// `provider`, such as `vm` or `p`.
///
/// Every screen then reads the same way: `provider.state.title`,
/// `provider.save(context)`, whatever the screen.
///
/// Bad, then good:
///
/// ```dart
/// ProviderBuilder<AddTaskProvider>(
///   select: (vm) => vm.state.titleError,
///   builder: (vm) {
///     return TextField(onChanged: vm.setTitle);
///   },
/// ),
///
/// ProviderBuilder<AddTaskProvider>(
///   select: (provider) => provider.state.titleError,
///   builder: (provider) {
///     return TextField(onChanged: provider.setTitle);
///   },
/// ),
/// ```
///
/// A parameter named `_`, which the function does not read, is left alone.
final class ProviderParameterName extends AnalysisRule {
  /// The diagnostic: `{0}` is the name of the parameter.
  static const LintCode code = LintCode(
    'provider_parameter_name',
    "The provider is named '{0}'.",
    correctionMessage: "Name it 'provider'.",
    severity: DiagnosticSeverity.WARNING,
  );

  /// The name a parameter holding a provider takes.
  static const String expected = 'provider';

  /// The rule, as the plugin registers it.
  ProviderParameterName()
    : super(
        name: 'provider_parameter_name',
        description: "A parameter that holds a provider is named 'provider'.",
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addFormalParameterList(this, _Visitor(rule: this));
  }
}

/// Reports the parameters that break [ProviderParameterName].
final class _Visitor extends SimpleAstVisitor<void> {
  final ProviderParameterName rule;

  _Visitor({required this.rule});

  @override
  void visitFormalParameterList(FormalParameterList node) {
    final providers = <FormalParameter>[
      for (final parameter in node.parameters)
        if (_holdsAProvider(parameter)) parameter,
    ];
    if (providers.length != 1) return;
    final parameter = providers.single;
    final name = parameter.name;
    if (name == null ||
        name.lexeme == ProviderParameterName.expected ||
        name.lexeme == '_') {
      return;
    }
    rule.reportAtToken(name, arguments: <Object>[name.lexeme]);
  }

  /// Whether [parameter] holds a provider of the app, through a bound too.
  /// Two of them in one list cannot both be named `provider`, so neither
  /// is reported.
  static bool _holdsAProvider(FormalParameter parameter) {
    final declared = parameter.declaredFragment?.element.type;
    final type = declared is TypeParameterType ? declared.bound : declared;
    return type is InterfaceType && ProviderFile.isProvider(type.element);
  }
}
