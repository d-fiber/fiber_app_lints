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

/// A warning on an app that imports a library meant for its services
/// package, such as `package:fiber_log/fiber_log.dart`.
///
/// An app only writes logs, from its providers, with the `log` getter of
/// `ProviderNotifier`: every library of log is reported, the writing one
/// included, so that a view or a helper cannot log on its own. Starting,
/// reading, sending and clearing the logs belongs to the services package. The same goes for the analytics:
/// `fiber_services_analytika` starts, reads, sends and deletes them and
/// records the custom events, and
/// `fiber_analytika` holds their tables, so every library of
/// both is reported, and an app gets only the app side of the analytics,
/// from the entry library of `fiber_app`, `package:fiber_app/fiber_app.dart`
/// or, from fiber_app 7, the one of its family such as
/// `package:fiber_app/mobile.dart`, which brings
/// `fiber_app_analytika`. A provider that wants an event recorded calls a
/// service, which writes it with its `analytika` getter.
/// What the app keeps of the media of the network is listed, counted and
/// cleared by `fiber_services_network_media`, so a screen that shows the
/// size of the cache gets it from a service. The device, read by the
/// native code of `fiber_services`, is read by the services alone,
/// through the `daemon` getter of `ServiceImpl`: a screen gets what it
/// shows of it from a service. Those libraries are
/// still reachable from the app, so without this rule nothing stops a
/// screen from reading the logs of the user, or the device, directly.
///
/// Bad, then good:
///
/// ```dart
/// import 'package:fiber_log/fiber_log.dart';
///
/// import 'package:fiber_app/fiber_app.dart';
/// ```
///
/// Only apps include `package:fiber_app/lints.yaml`, so the services package
/// itself is never reported.
final class ServicesOnlyImport extends AnalysisRule {
  /// The diagnostic: `{0}` is the URI of the library.
  static const LintCode code = LintCode(
    'services_only_import',
    "'{0}' belongs to the services side: the app reads it through its "
        'services package, and writes logs from a provider, with its log getter.',
    correctionMessage:
        'Import the entry library of fiber_app, package:fiber_app/fiber_app.dart or, from fiber_app 7, '
        'the one of the family of the app such as package:fiber_app/mobile.dart, or move this code to the '
        'services package.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ServicesOnlyImport()
    : super(
        name: 'services_only_import',
        description:
            'An app does not import the libraries of the services side of '
            'Fiber.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    final visitor = _Visitor(this);
    registry
      ..addImportDirective(this, visitor)
      ..addExportDirective(this, visitor);
  }
}

/// The packages whose libraries only the services side imports.
const Set<String> _servicesPackages = {
  'fiber_services',
  'fiber_analytika',
  'fiber_services_analytika',
  'fiber_database',
  'fiber_log',
  'fiber_services_network_media',
};

/// Whether [uri] is a library of the services side that an app must not
/// import.
bool _isServicesOnly(String uri) {
  if (!uri.startsWith('package:')) return false;
  final package = uri.substring('package:'.length).split('/').first;
  return _servicesPackages.contains(package);
}

/// Reports the directives that break [ServicesOnlyImport].
final class _Visitor extends SimpleAstVisitor<void> {
  final ServicesOnlyImport rule;

  _Visitor(this.rule);

  @override
  void visitImportDirective(ImportDirective node) => _check(node);

  @override
  void visitExportDirective(ExportDirective node) => _check(node);

  void _check(NamespaceDirective node) {
    for (final literal in <StringLiteral>[
      node.uri,
      for (final configuration in node.configurations) configuration.uri,
    ]) {
      final uri = literal.stringValue;
      if (uri != null && _isServicesOnly(uri)) {
        rule.reportAtNode(literal, arguments: [uri]);
      }
    }
  }
}
