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
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_members.dart';
import 'package:path/path.dart' as p;

/// A warning on a field of the state the view shows, written by the
/// provider with no `notifyListeners()` after it.
///
/// The view rebuilds when the provider notifies. A field written without
/// it stays old on the screen until something else notifies, which looks
/// like a bug of the screen and is hard to find. A field the view shows is
/// a public one, or a private one read by a public member of the state,
/// by an extension on the state or by a public getter of the provider. A
/// private field only the provider reads, such as a draft title kept for
/// `save`, can be written silently.
///
/// The public members are read, the private methods passed as values,
/// such as `stream.listen(_onTasks)`, every callback, and `initState`
/// after its first `await`: before it, the first frame is not built yet.
/// A call to a member that notifies counts as a notify. A closure that
/// runs on the spot, such as the one of `items.forEach`, belongs to the
/// code around it; one that runs later, such as the one of `listen`,
/// `then` or `Timer`, notifies itself. A controller of the state, such as
/// a `TextEditingController`, tells its own widgets when it changes.
///
/// Bad, then good:
///
/// ```dart
/// void _onTasks(List<Task> tasks) {
///   state.tasks = tasks;
/// }
///
/// void _onTasks(List<Task> tasks) {
///   state.tasks = tasks;
///   notifyListeners();
/// }
/// ```
final class NotifyAfterWrite extends AnalysisRule {
  /// The diagnostic.
  static const LintCode code = LintCode(
    'notify_after_write',
    "'{0}' is shown by the view, but nothing tells it that it changed.",
    correctionMessage: 'Call notifyListeners() after writing it.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  NotifyAfterWrite()
    : super(
        name: 'notify_after_write',
        description:
            'A provider calls notifyListeners() after writing a field of '
            'the state that the view shows.',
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
}

/// Checks the providers of a file for [NotifyAfterWrite].
final class _Visitor extends SimpleAstVisitor<void> {
  final NotifyAfterWrite rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final path = context.currentUnit?.file.path ?? '';
    if (!p.basename(path).endsWith(ProviderFile.suffix)) return;
    for (final provider in ProviderFile.providersOf(node)) {
      _Check(
        rule: rule,
        members: ProviderMembers(provider: provider, unit: node),
        unit: node,
      ).run();
    }
  }
}

/// A write of a shown field, or a notify, in the order of a body.
final class _Event {
  /// Where it happens.
  final AstNode node;

  /// The field written, or `null` for a notify.
  final FieldElement? field;

  const _Event({required this.node, required this.field});
}

/// The check of one provider.
final class _Check {
  /// The hook that starts before the first frame is built.
  static const String initState = 'initState';
  final NotifyAfterWrite rule;
  final ProviderMembers members;
  final Set<FieldElement> shown;
  final Map<Element, FieldElement?> _writes = <Element, FieldElement?>{};
  final Set<Element> _tornOff;

  _Check({
    required this.rule,
    required this.members,
    required CompilationUnit unit,
  }) : shown = _shownIn(members: members, unit: unit),
       _tornOff = members.tornOff();

  void run() {
    final closures = <FunctionExpression>[];
    for (final member in members.provider.declaration.body.members) {
      if (member is MethodDeclaration && member.name.lexeme == 'dispose') {
        continue;
      }
      final collector = _Closures();
      member.accept(collector);
      closures.addAll(collector.found);
      if (member is! MethodDeclaration) continue;
      final name = member.name.lexeme;
      final element = member.declaredFragment?.element.baseElement;
      if (name == initState) {
        final first = _firstAwaitIn(member.body);
        if (first != null) {
          _report(
            eventsOf(member.body).where((event) => event.node.offset > first),
          );
        }
      } else if (!name.startsWith('_') || _tornOff.contains(element)) {
        _report(eventsOf(member.body));
      }
    }
    for (final closure in closures) {
      _report(eventsOf(closure.body));
    }
  }

  /// The writes of shown fields and the notifies of [body], in order,
  /// closures left out.
  List<_Event> eventsOf(FunctionBody body) {
    final walker = _Walker(this);
    body.accept(walker);
    return walker.events;
  }

  /// The shown field [member] writes with no notify, or `null`.
  FieldElement? writeOf(Element member) {
    if (_writes.containsKey(member)) return _writes[member];
    _writes[member] = null;
    final body = members.bodies[member];
    final events = body == null ? const <_Event>[] : eventsOf(body);
    return _writes[member] = _unmatched(events)?.field;
  }

  void _report(Iterable<_Event> events) {
    final unmatched = _unmatched(events);
    if (unmatched != null) {
      _reportAt(unmatched);
    }
  }

  void _reportAt(_Event event) => rule.reportAtNode(
    event.node,
    arguments: <Object>[event.field?.name ?? ''],
  );

  static _Event? _unmatched(Iterable<_Event> events) {
    _Event? pending;
    for (final event in events) {
      pending = event.field == null ? null : event;
    }
    return pending;
  }

  static int? _firstAwaitIn(FunctionBody body) {
    final finder = _FirstAwait();
    body.accept(finder);
    return finder.offset;
  }

  /// The public fields of the state, and its private fields read by a
  /// public member of the state, by an extension on the state, or by a
  /// public getter of the provider.
  static Set<FieldElement> _shownIn({
    required ProviderMembers members,
    required CompilationUnit unit,
  }) {
    final changes = members.changes;
    final reads = _Reads(members);
    for (final state in changes.states) {
      for (final field in state.fields) {
        if (!field.isStatic && !(field.name ?? '_').startsWith('_')) {
          reads.found.add(field.baseElement);
        }
      }
    }
    for (final declaration in unit.declarations) {
      final element = declaration.declaredFragment?.element;
      if (declaration is ExtensionDeclaration &&
          element is ExtensionElement &&
          changes.states.contains(element.extendedType.element)) {
        declaration.accept(reads);
      }
      if (declaration is ClassDeclaration && changes.states.contains(element)) {
        _publicMembersOf(declaration).forEach(reads.read);
      }
    }
    for (final member in _publicMembersOf(members.provider.declaration)) {
      if (member is MethodDeclaration && member.isGetter) {
        reads.read(member);
      }
    }
    return reads.found;
  }

  static Iterable<ClassMember> _publicMembersOf(ClassDeclaration declaration) =>
      declaration.body.members.where(
        (member) =>
            member is MethodDeclaration &&
            !member.isStatic &&
            !member.name.lexeme.startsWith('_'),
      );
}

/// The events of a body, closures left out.
final class _Walker extends RecursiveAstVisitor<void> {
  final _Check check;
  final List<_Event> events = <_Event>[];

  _Walker(this.check);

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (Inline.runsOnTheSpot(node)) {
      super.visitFunctionExpression(node);
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);
    if (ProviderMembers.isNotify(node)) {
      events.add(_Event(node: node, field: null));
      return;
    }
    if (!_called(node)) {
      _changed(node);
    }
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    super.visitAssignmentExpression(node);
    if (!_called(node)) {
      _changed(node);
    }
  }

  @override
  void visitPrefixExpression(PrefixExpression node) {
    super.visitPrefixExpression(node);
    _changed(node);
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    super.visitPostfixExpression(node);
    _changed(node);
  }

  /// Adds the event of a member of the file [node] calls, and tells
  /// whether it called one.
  bool _called(AstNode node) {
    final members = check.members;
    final callee = members.calleeOf(node);
    if (callee == null) return false;
    if (members.notifies(callee)) {
      events.add(_Event(node: node, field: null));
      return true;
    }
    final field = check.writeOf(callee);
    if (field != null) {
      events.add(_Event(node: node, field: field));
    }
    return true;
  }

  void _changed(AstNode node) {
    final field = check.members.changes.fieldChangedBy(node);
    final type = field?.type.element;
    if (field != null &&
        check.shown.contains(field) &&
        !(type != null && FlutterElement.isController(type))) {
      events.add(_Event(node: node, field: field));
    }
  }
}

/// The fields of the state a code reads.
final class _Reads extends RecursiveAstVisitor<void> {
  final ProviderMembers members;
  final Set<FieldElement> found = <FieldElement>{};

  _Reads(this.members);

  void read(AstNode node) => node.accept(this);

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final field = members.changes.fieldOf(node.element);
    if (field != null) {
      found.add(field);
    }
    super.visitSimpleIdentifier(node);
  }
}

/// The closures of a member that run later, nested ones included.
final class _Closures extends RecursiveAstVisitor<void> {
  final List<FunctionExpression> found = <FunctionExpression>[];

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (!Inline.runsOnTheSpot(node)) {
      found.add(node);
    }
    super.visitFunctionExpression(node);
  }
}

/// The closures that run where they are written, before the code after
/// them: the callback of `forEach`, `map`, `where` or `sort`, of
/// `List.generate`, or a closure called at once.
///
/// ```dart
/// tasks.forEach((task) => state.items.add(task.id)); // on the spot
/// stream.listen((tasks) => state.tasks = tasks); // later
/// ```
final class Inline {
  /// The methods of `dart:core` that call their callback before they
  /// return.
  static const Set<String> methods = <String>{
    'any',
    'every',
    'expand',
    'firstWhere',
    'fold',
    'forEach',
    'generate',
    'indexWhere',
    'lastIndexWhere',
    'lastWhere',
    'map',
    'putIfAbsent',
    'reduce',
    'removeWhere',
    'retainWhere',
    'singleWhere',
    'skipWhile',
    'sort',
    'takeWhile',
    'update',
    'updateAll',
    'where',
  };

  const Inline._();

  /// Whether [closure] runs where it is written.
  static bool runsOnTheSpot(FunctionExpression closure) {
    final parent = closure.parent;
    if (parent is FunctionExpressionInvocation) {
      return parent.function == closure;
    }
    final list = parent is NamedArgument ? parent.parent : parent;
    final call = list is ArgumentList ? list.parent : null;
    final name = switch (call) {
      MethodInvocation() => call.methodName.name,
      InstanceCreationExpression() => call.constructorName.name?.name,
      _ => null,
    };
    return name != null && methods.contains(name);
  }
}

/// Where the first `await` of a body is, closures left out.
final class _FirstAwait extends RecursiveAstVisitor<void> {
  int? offset;

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitAwaitExpression(AwaitExpression node) {
    offset ??= node.offset;
    super.visitAwaitExpression(node);
  }
}
