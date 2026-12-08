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
import 'package:analyzer/error/error.dart';
import 'package:analyzer/error/listener.dart';
import 'package:fiber_app_lints/src/analysis/project/fiber_app_project.dart';
import 'package:fiber_lint_foundation/lint_foundation.dart';

/// A rule of the app side of a Fiber project, checked only in a package
/// that depends on `fiber_app`.
///
/// The plugin also runs in a package that uses provider without being an
/// app, such as the example of app_lints, which gets the rules about
/// provider. A rule about screens, texts or features would report
/// everything there, so it is wrapped once, where the plugin
/// registers it, instead of each rule asking:
///
/// ```dart
/// registry.registerLints(<Lint>[
///   ...providerLints,
///   ...AppOnlyRule.all(<Lint>[...commonLints, ...appLints]),
/// ]);
/// ```
///
/// The name, the codes and the messages are those of the wrapped rule, so
/// `// ignore:` comments and `diagnostics:` settings stay the same.
final class AppOnlyRule extends AnalysisRule {
  /// The rule that reports.
  final AnalysisRule rule;

  /// [rule], silent outside an app.
  AppOnlyRule(this.rule)
    : super(name: rule.name, description: rule.description, state: rule.state);

  /// Each of [lints], with its rule checked only in an app and the same
  /// quick fixes.
  static List<Lint> all(List<Lint> lints) => <Lint>[
    for (final lint in lints)
      Lint(
        rule: AppOnlyRule(lint.rule),
        fixes: lint.fixes,
        isOptIn: lint.isOptIn,
      ),
  ];

  @override
  DiagnosticCode get diagnosticCode => rule.diagnosticCode;

  @override
  List<DiagnosticCode> get diagnosticCodes => rule.diagnosticCodes;

  @override
  List<String> get incompatibleRules => rule.incompatibleRules;

  @override
  set reporter(DiagnosticReporter value) {
    super.reporter = value;
    rule.reporter = value;
  }

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (FiberAppProject.isApp(context)) {
      rule.registerNodeProcessors(registry, context);
    }
  }
}
