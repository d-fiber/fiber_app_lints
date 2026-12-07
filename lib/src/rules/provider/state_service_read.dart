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
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/provider/service_read.dart';

/// A warning on a state, or one of its extensions, that follows a stream
/// of `Services`, calls a service or gives a whole service; and on a
/// public member of a provider that gives a whole service.
///
/// An extension may read a value of a service as it is now, such as
/// `Services.network.isReachable.value`. A value the screen follows lives
/// in the state instead: the provider gives it to the constructor of the
/// state, then updates it from the stream, so the screen rebuilds when it
/// changes.
///
/// Bad, then good:
///
/// ```dart
/// extension CounterStateExtension on CounterState {
///   Stream<bool> get reachable => Services.network.isReachable.stream;
/// }
///
/// final class CounterState {
///   bool isReachable;
///
///   CounterState({required this.isReachable});
/// }
/// ```
///
/// A whole service, such as `Services.tasks.task` or the group
/// `Services.tasks`, given by the state, an extension or a public member
/// of the provider, lets the view call the services itself. The view gets
/// the values it shows, and a method of the provider calls the service:
///
/// ```dart
/// // Reported
/// extension TasksStateExtension on TasksState {
///   TaskService get tasks => Services.tasks.task;
/// }
///
/// // Expected
/// final class TasksProvider extends ProviderNotifier<TasksState> {
///   final TaskService _tasks = Services.tasks.task;
/// }
/// ```
final class StateServiceRead extends AnalysisRule {
  /// The diagnostic: `{0}` is what is wrong, `{1}` how to fix it.
  static const LintCode code = LintCode(
    'state_service_read',
    '{0}',
    correctionMessage: '{1}',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  StateServiceRead()
    : super(
        name: 'state_service_read',
        description:
            'A state and its extensions read values of Services, never its '
            'streams, its methods or a whole service.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory) return;
    registry.addCompilationUnit(this, _Visitor(this));
  }
}

/// Reports the reads that break [StateServiceRead].
final class _Visitor extends SimpleAstVisitor<void> {
  final StateServiceRead rule;

  _Visitor(this.rule);

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final checked = <AstNode>{};
    for (final provider in ProviderFile.providersOf(node)) {
      final state = provider.stateIn(node);
      if (state == null) continue;
      for (final member in node.declarations) {
        final isState = member == state;
        final isExtension =
            member is ExtensionDeclaration &&
            member.declaredFragment?.element.extendedType.element ==
                provider.state.element;
        if ((isState || isExtension) && checked.add(member)) {
          final reads = _ServiceReads();
          member.accept(reads);
          reads.found.forEach(_check);
        }
      }
      if (checked.add(provider.declaration)) {
        _checkProvider(provider.declaration);
      }
    }
  }

  /// Reports the public members of [provider] that give a whole service.
  void _checkProvider(ClassDeclaration provider) {
    for (final member in provider.body.members) {
      final isPublic = switch (member) {
        MethodDeclaration(:final name, :final isStatic) =>
          !isStatic && !name.lexeme.startsWith('_'),
        FieldDeclaration(:final fields, :final isStatic) =>
          !isStatic &&
              fields.variables.any(
                (variable) => !variable.name.lexeme.startsWith('_'),
              ),
        _ => false,
      };
      if (!isPublic) continue;
      final reads = _ServiceReads();
      member.accept(reads);
      for (final read in reads.found) {
        if (_isGiven(read.chain) && _isWholeService(read)) {
          rule.reportAtNode(
            read.chain,
            arguments: <Object>[
              'The provider gives a whole service to the view.',
              'Keep the service in a private field of the provider, and give the view the values it shows and methods that call it.',
            ],
          );
        }
      }
    }
  }

  /// Whether [chain] is what a member gives: the body of `=>`, a `return`
  /// or the value of a field.
  static bool _isGiven(Expression chain) {
    final parent = chain.parent;
    return switch (parent) {
      ExpressionFunctionBody() => parent.parent is MethodDeclaration,
      ReturnStatement() =>
        parent.thisOrAncestorOfType<FunctionBody>()?.parent
            is MethodDeclaration,
      VariableDeclaration() => parent.parent?.parent is FieldDeclaration,
      _ => false,
    };
  }

  /// Whether [read] ends on a service or a group of services, such as
  /// `Services.tasks.task` or `Services.tasks`, rather than on a value: its
  /// last member is a getter of `Services` or of one of its groups.
  static bool _isWholeService(ServiceRead read) {
    final chain = read.chain;
    final services = read.services.element;
    final element = switch (chain) {
      PrefixedIdentifier(:final identifier) => identifier.element,
      PropertyAccess(:final propertyName) => propertyName.element,
      _ => null,
    };
    if (element is! GetterElement || services is! ClassElement) return false;
    final owner = element.enclosingElement;
    if (owner == services) return true;
    for (final field in services.fields) {
      if (field.isStatic && field.type.element == owner) return true;
    }
    return false;
  }

  void _check(ServiceRead read) {
    final names = read.names;
    final beforeValue = names.contains('value')
        ? names.sublist(0, names.indexOf('value'))
        : names;
    final cascade = read.chain.parent;
    if (beforeValue.contains('stream')) {
      rule.reportAtNode(
        read.chain,
        arguments: <Object>[
          'The state follows a stream of Services.',
          'Declare the value in the state, give Services.x.value to its constructor from the provider, and update it from a listen of the stream in the provider.',
        ],
      );
    } else if (cascade is CascadeExpression && cascade.target == read.chain) {
      _reportCall(cascade);
    } else if ((read.isCall && beforeValue.length == names.length) ||
        _isTearOff(read.chain)) {
      _reportCall(read.chain);
    } else if (_isWholeService(read)) {
      rule.reportAtNode(
        read.chain,
        arguments: <Object>[
          'The state gives a whole service, which the view could call.',
          'Give the value the screen shows, such as Services.x.y.value, and call the service from a method of the provider.',
        ],
      );
    }
  }

  void _reportCall(Expression call) {
    rule.reportAtNode(
      call,
      arguments: <Object>[
        'The state calls a service.',
        'Call the service from a method of the provider: the state only reads values.',
      ],
    );
  }

  /// Whether [chain] takes a method of a service without calling it, such
  /// as `Services.network.refresh`.
  static bool _isTearOff(Expression chain) {
    final element = switch (chain) {
      PrefixedIdentifier(:final identifier) => identifier.element,
      PropertyAccess(:final propertyName) => propertyName.element,
      _ => null,
    };
    return element is MethodElement;
  }
}

/// The reads of `Services` inside a declaration.
final class _ServiceReads extends RecursiveAstVisitor<void> {
  final List<ServiceRead> found = <ServiceRead>[];

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final read = ServiceRead.of(node);
    if (read != null) {
      found.add(read);
    }
  }
}
