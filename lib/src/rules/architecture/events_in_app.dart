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

import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/rules/base/file_scope.dart';
import 'package:fiber_app_lints/src/rules/base/scoped_rule.dart';
import 'package:fiber_lint/rule_kit.dart';

/// A warning on the events of the services reached from the app: an
/// `@Event`, `events`, `EventStream`, `FakeEvents` or an import of
/// `gen/events/`.
///
/// An event goes from one service to the others, inside the services
/// package. The app reads what a service gives in its contract: a service
/// that listens to an event keeps what it learns in an `Observable`, which
/// a provider reads.
///
/// Bad, then good:
///
/// ```dart
/// events.payments.paymentSucceeded.listen((paymentSucceeded) => notifyListeners());
///
/// Services.orders.order.paidOrders.listen(onPaidOrders);
/// ```
///
/// Tests are not reported.
final class EventsInApp extends ScopedRule {
  /// The classes of fiber_services that only a service uses.
  static const List<String> serviceTypes = <String>['Event', 'EventHub', 'EventName', 'EventStream', 'EventsWriter'];

  /// The diagnostic: `{0}` is what the app reaches.
  static const LintCode code = LintCode(
    'events_in_app',
    "'{0}' is an event of the services: the app neither sends nor listens to them.",
    correctionMessage: 'Read what the service that listens gives in its contract, such as an Observable.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  EventsInApp()
    : super(code: code, scope: FileScope.outsideTests, description: 'The app neither sends nor listens to the events.');

  @override
  void registerIn({required RuleVisitorRegistry registry, required RuleContext context}) =>
      registry.addCompilationUnit(this, _Visitor(rule: this, context: context));

  /// Whether [element] is a class of the events: one of [serviceTypes] of
  /// fiber_services, or `FakeEvents` of a `gen/fakes.g.dart`.
  static bool isEventClass(Element? element) {
    if (element is! InterfaceElement) return false;
    final library = '${element.library.uri}';
    return (serviceTypes.contains(element.name) && library.startsWith('package:fiber_services/')) ||
        (element.name == 'FakeEvents' && library.endsWith('/gen/fakes.g.dart'));
  }

  /// Whether [type] is an `EventStream` of fiber_services.
  static bool isEventStream(DartType? type) =>
      type is InterfaceType && type.element.name == 'EventStream' && isEventClass(type.element);
}

/// Reports what breaks [EventsInApp].
final class _Visitor extends RuleVisitor<EventsInApp> {
  _Visitor({required super.rule, required super.context});

  @override
  void visitCompilationUnit(CompilationUnit node) => node.accept(_Uses(rule));
}

/// Finds the events in a file of the app.
final class _Uses extends RecursiveAstVisitor<void> {
  final EventsInApp rule;

  _Uses(this.rule);

  @override
  void visitImportDirective(ImportDirective node) {
    final uri = node.uri.stringValue ?? '';
    if (uri.contains('/gen/events/')) rule.reportAtNode(node.uri, arguments: <Object>[uri]);
  }

  @override
  void visitCommentReference(CommentReference node) {}

  @override
  void visitNamedType(NamedType node) {
    if (EventsInApp.isEventClass(node.element)) {
      rule.reportAtToken(node.name, arguments: <Object>[node.name.lexeme]);
      return;
    }
    super.visitNamedType(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (EventsInApp.isEventClass(node.element)) rule.reportAtNode(node, arguments: <Object>[node.name]);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (EventsInApp.isEventStream(node.realTarget?.staticType)) {
      rule.reportAtNode(node.methodName, arguments: <Object>[node.methodName.name]);
    }
    super.visitMethodInvocation(node);
  }
}
