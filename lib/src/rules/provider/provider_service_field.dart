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
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/provider/service_read.dart';
import 'package:fiber_app_lints/src/rules/base/file_scope.dart';
import 'package:fiber_app_lints/src/rules/base/scoped_rule.dart';
import 'package:fiber_lint/fiber_lint.dart';

/// A warning on a provider that reads `Services` elsewhere than in a
/// private final field at the top of the class, or in the state it gives
/// to `super`.
///
/// The services a provider uses are then listed at the top of the class,
/// and its methods read them through one short name.
///
/// Good:
///
/// ```dart
/// final class CounterProvider extends ProviderNotifier<CounterState> {
///   final _network = Services.network;
///
///   CounterProvider()
///     : super(
///         CounterState(isReachable: Services.network.isReachable.value),
///       ) {
///     _network.isReachable.stream.listen(_onReachable).store(this);
///   }
/// }
/// ```
///
/// The values given to `super` are read from `Services` itself, since a
/// field is not ready yet there. Everywhere else, streams, values and
/// methods alike, the provider goes through its field. The fields come
/// first, as `fields_first` asks.
final class ProviderServiceField extends ScopedRule {
  /// The diagnostic: `{0}` is what is wrong, `{1}` how to fix it.
  static const LintCode code = LintCode(
    'provider_service_field',
    '{0}',
    correctionMessage: '{1}',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ProviderServiceField()
    : super(
        code: code,
        scope: FileScope.outsideTests,
        description:
            'A provider reads Services through a private final field at the '
            'top of the class.',
      );

  @override
  void registerIn(RuleVisitorRegistry registry, RuleContext context) =>
      registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
}

/// The names `Services` gives to the values a field must not keep.
const Set<String> _readings = <String>{'value', 'stream'};

/// Reports the reads that break [ProviderServiceField].
final class _Visitor extends RuleVisitor<ProviderServiceField> {
  _Visitor({required super.rule, required super.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    for (final provider in ProviderFile.providersOf(node)) {
      final reads = _ServiceReads();
      provider.declaration.accept(reads);
      final firstCode = _firstCode(provider.declaration);
      for (final read in reads.found) {
        _check(read: read, firstCode: firstCode);
      }
    }
    for (final extension in node.declarations) {
      if (extension is ExtensionDeclaration && _extendsProvider(extension)) {
        final reads = _ServiceReads();
        extension.accept(reads);
        reads.found.forEach(_reportOutsideField);
      }
    }
  }

  /// Whether [extension] adds members to a provider, where `Services` is
  /// read as in the provider itself.
  static bool _extendsProvider(ExtensionDeclaration extension) {
    final extended = extension.declaredFragment?.element.extendedType;
    return extended is InterfaceType && ProviderFile.isProvider(extended.element);
  }

  void _reportOutsideField(ServiceRead read) {
    rule.reportAtNode(
      read.chain,
      arguments: <Object>[
        'The provider reads Services outside of a field.',
        'Declare a private final field at the top of the class, such as final _network = Services.network;, then read _network here.',
      ],
    );
  }

  void _check({required ServiceRead read, required int firstCode}) {
    if (_isGivenToSuper(read.chain)) return;
    final field = _fieldOf(read.chain);
    if (field == null) {
      _reportOutsideField(read);
      return;
    }
    final declaration = field.parent!.parent! as FieldDeclaration;
    final name = field.name.lexeme;
    final isKept =
        name.startsWith('_') && declaration.fields.isFinal && !declaration.isStatic && declaration.offset < firstCode;
    if (!isKept) {
      rule.reportAtToken(
        field.name,
        arguments: <Object>[
          "'$name' keeps a service, so it is private, final and at the top of the class.",
          'Write it as final _network = Services.network;, with the other fields at the top of the class, above the constructor.',
        ],
      );
    } else if (read.isCall || read.names.any(_readings.contains)) {
      rule.reportAtNode(
        read.chain,
        arguments: <Object>[
          "'$name' keeps a value of a service, which is read once.",
          'Keep the service itself, such as final _network = Services.network;, and read its value or its stream where it is needed.',
        ],
      );
    }
  }

  /// The field whose value is [chain] itself, or `null`.
  static VariableDeclaration? _fieldOf(Expression chain) {
    final variable = chain.parent;
    if (variable is VariableDeclaration &&
        variable.initializer == chain &&
        variable.parent?.parent is FieldDeclaration) {
      return variable;
    }
    return null;
  }

  /// Whether [node] is inside the arguments of a `super(...)` of a
  /// constructor, or of a `this(...)` that leads to one.
  static bool _isGivenToSuper(AstNode node) =>
      node.thisOrAncestorOfType<SuperConstructorInvocation>() != null ||
      node.thisOrAncestorOfType<RedirectingConstructorInvocation>() != null;

  /// Where the first method of [provider] starts: the fields of the
  /// services sit above, at the top of the class.
  static int _firstCode(ClassDeclaration provider) {
    for (final member in provider.body.members) {
      if (member is MethodDeclaration) return member.offset;
    }
    return provider.end;
  }
}

/// The reads of `Services` inside a class.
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
