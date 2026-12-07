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
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on a member of a provider, of its state or of their
/// extensions that nothing reads.
///
/// - A public member is what the view reads, as `provider.<member>`,
///   `provider.state.<member>`, through a variable that holds one of them,
///   or on the class for a static member, such as
///   `AddTaskProvider.maxLength`: one the views of the folder never read is
///   made private when the provider uses it, or removed. The widgets of the
///   `widgets/` folder and the tests do not count: they get values and
///   callbacks from the view.
/// - A private member, or one of the extension without a name, is read in
///   the file of the provider: one the file never names again is removed.
///
/// The provider then shows at a glance what the screen uses, and nothing
/// stays behind once the screen changed.
///
/// Bad, then good:
///
/// ```dart
/// // add_task_provider.dart, the view reads titleError only
/// final class AddTaskState {
///   AddTaskError? error;
///   String _draft = '';
/// }
///
/// final class AddTaskState {
///   AddTaskError? _error;
/// }
/// ```
///
/// What a member overrides, such as `dispose`, and the constructors are
/// left alone. The rule reads the views when the file of the provider is
/// analyzed: in the editor, a view changed since is seen the next time the
/// provider is opened.
final class UnusedProviderMember extends AnalysisRule {
  /// The diagnostic: `{0}` is the member, `{1}` why it is unused, `{2}`
  /// what to do.
  static const LintCode code = LintCode(
    'unused_provider_member',
    "'{0}' is {1}.",
    correctionMessage: '{2}',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  UnusedProviderMember()
    : super(
        name: 'unused_provider_member',
        description:
            'A public member of a provider or its state is read by the '
            'view, a private one by the file of the provider.',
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

/// Reports the members that break [UnusedProviderMember].
final class _Visitor extends SimpleAstVisitor<void> {
  final UnusedProviderMember rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    if (file == null) return;
    final providers = ProviderFile.providersOf(node);
    if (providers.isEmpty) return;
    final types = <String>{
      for (final provider in providers) ...<String>[
        provider.name,
        provider.stateName,
      ],
    };
    final views = _ViewReads(types);
    for (final content in _viewsNextTo(file)) {
      parseString(
        content: content,
        throwIfDiagnostics: false,
      ).unit.accept(views);
      views.clearLocals();
    }
    final references = _References();
    for (final unit in context.allUnits) {
      unit.unit.accept(references);
    }
    for (final provider in providers) {
      final state = provider.stateIn(node);
      final members = <ClassMember>[
        ...provider.declaration.body.members,
        ...?state?.body.members,
      ];
      for (final member in members) {
        for (final declared in _namesOf(member)) {
          _check(
            member: declared,
            views: views.names,
            references: references.found,
            scoped: false,
          );
        }
      }
      for (final declaration in node.declarations) {
        final extended = declaration is ExtensionDeclaration
            ? declaration.declaredFragment?.element.extendedType.element
            : null;
        if (declaration is! ExtensionDeclaration ||
            extended == null ||
            (extended != provider.state.element &&
                extended != provider.declaration.declaredFragment?.element)) {
          continue;
        }
        final scoped = declaration.name == null;
        for (final member in declaration.body.members) {
          for (final declared in _namesOf(member)) {
            _check(
              member: declared,
              views: views.names,
              references: references.found,
              scoped: scoped,
            );
          }
        }
      }
    }
  }

  void _check({
    required _Member member,
    required Set<String> views,
    required Set<Element> references,
    required bool scoped,
  }) {
    final text = member.name.lexeme;
    if (text.startsWith('_') || scoped) {
      final element = member.element;
      if (element != null && !references.contains(_normalized(element))) {
        rule.reportAtToken(
          member.name,
          arguments: <Object>[
            text,
            'never read in this file',
            "Remove '$text'.",
          ],
        );
      }
      return;
    }
    if (views.contains(text)) return;
    rule.reportAtToken(
      member.name,
      arguments: <Object>[
        text,
        'public but read by no view',
        "Make it private, '_$text', when only the provider reads it, or remove it.",
      ],
    );
  }

  /// The names [member] declares, or none for a constructor or an
  /// override.
  static List<_Member> _namesOf(ClassMember member) {
    if (member is ConstructorDeclaration ||
        member.metadata.any((note) => note.name.name == 'override')) {
      return const <_Member>[];
    }
    final declared = <_Member>[
      if (member is MethodDeclaration)
        _Member(name: member.name, element: member.declaredFragment?.element),
      if (member is FieldDeclaration)
        for (final variable in member.fields.variables)
          _Member(
            name: variable.name,
            element: variable.declaredFragment?.element,
          ),
    ];
    return <_Member>[
      for (final candidate in declared)
        if (!_overrides(candidate.element)) candidate,
    ];
  }

  /// Whether [element] overrides a member of a class its class extends,
  /// implements or mixes in, written with `@override` or not.
  static bool _overrides(Element? element) {
    final owner = element?.enclosingElement;
    final name = element is PropertyAccessorElement
        ? element.variable.name
        : element?.name;
    if (owner is! InterfaceElement || name == null || name.startsWith('_')) {
      return false;
    }
    return owner.allSupertypes.any(
      (type) =>
          type.element.getMethod(name) != null ||
          type.element.getGetter(name) != null ||
          type.element.getSetter(name) != null,
    );
  }

  /// The views of the folder of [file], as they are written.
  static List<String> _viewsNextTo(File file) {
    try {
      return <String>[
        for (final child in file.parent.getChildren())
          if (child is File && ViewFile.isView(child.path))
            child.readAsStringSync(),
      ];
    } on FileSystemException {
      return const <String>[];
    }
  }
}

/// The element a reference to [element] is counted on: the variable of a
/// getter or a setter, the declaration of a member of a generic class.
Element _normalized(Element element) {
  final base = element.baseElement;
  return base is PropertyAccessorElement ? base.variable.baseElement : base;
}

/// A member declared by a provider, its state or their extensions.
final class _Member {
  /// The name of the member, where it is reported.
  final Token name;

  /// The member, or `null` when it is not resolved.
  final Element? element;

  const _Member({required this.name, required this.element});
}

/// The elements a library names, its declarations and its comments left
/// out.
final class _References extends RecursiveAstVisitor<void> {
  final Set<Element> found = <Element>{};

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    _add(node.readElement);
    _add(node.writeElement);
    super.visitAssignmentExpression(node);
  }

  @override
  void visitComment(Comment node) {}

  @override
  void visitFieldFormalParameter(FieldFormalParameter node) {
    final element = node.declaredFragment?.element;
    if (element is FieldFormalParameterElement) {
      _add(element.field);
    }
    super.visitFieldFormalParameter(node);
  }

  @override
  void visitPatternField(PatternField node) {
    _add(node.element);
    super.visitPatternField(node);
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    _add(node.readElement);
    _add(node.writeElement);
    super.visitPostfixExpression(node);
  }

  @override
  void visitPrefixExpression(PrefixExpression node) {
    _add(node.readElement);
    _add(node.writeElement);
    super.visitPrefixExpression(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!node.inDeclarationContext()) {
      _add(node.element);
    }
  }

  void _add(Element? element) {
    if (element != null) {
      found.add(_normalized(element));
    }
  }
}

/// The names a view reads on its provider, its state or their classes:
/// `provider.save()`, `provider?.save()`, `provider..save()`,
/// `provider.state.title`, `state.title` after
/// `final state = provider.state;`, `AddTaskProvider.maxLength`.
final class _ViewReads extends RecursiveAstVisitor<void> {
  /// The names of the provider and the state.
  final Set<String> types;

  /// The names read.
  final Set<String> names = <String>{};

  /// The variables of the view that hold the provider or its state.
  final Set<String> _roots = <String>{'provider'};

  _ViewReads(this.types);

  /// Forgets the variables of the view read last.
  void clearLocals() {
    _roots
      ..clear()
      ..add('provider');
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.realTarget;
    if (target != null && _isRead(target)) {
      names.add(node.methodName.name);
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitPatternField(PatternField node) {
    final pattern = node.parent;
    final name = node.effectiveName;
    if (pattern is ObjectPattern &&
        types.contains(pattern.type.name.lexeme) &&
        name != null) {
      names.add(name);
    }
    super.visitPatternField(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (_isRead(node.prefix)) {
      names.add(node.identifier.name);
    }
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (_isRead(node.realTarget)) {
      names.add(node.propertyName.name);
    }
    super.visitPropertyAccess(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    final parameters = node.parameters?.parameters ?? <FormalParameter>[];
    for (final parameter in parameters) {
      final name = parameter.name?.lexeme;
      if (name != null && _isTypedAsProvider(parameter)) {
        _roots.add(name);
      }
    }
    final argument = node.parent;
    if (argument is NamedArgument &&
        _callbacks.contains(argument.name.lexeme) &&
        _isOfProvider(argument.parent?.parent) &&
        parameters.isNotEmpty) {
      final name = parameters[parameters.length == 3 ? 1 : 0].name?.lexeme;
      if (name != null) {
        _roots.add(name);
      }
    }
    super.visitFunctionExpression(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final initializer = node.initializer;
    if (initializer != null && _holdsProvider(initializer)) {
      _roots.add(node.name.lexeme);
    }
    super.visitVariableDeclaration(node);
  }

  /// The arguments of `Provider` and `ProviderBuilder` whose callback
  /// gets the provider: first, or second after the context in
  /// `builder: (context, provider, child)`.
  static const Set<String> _callbacks = <String>{
    'builder',
    'childBuilder',
    'select',
  };

  /// Whether [parameter] is declared with the type of the provider or of
  /// its state, as `(TasksProvider tasks) => ...`.
  bool _isTypedAsProvider(FormalParameter parameter) {
    final type = parameter.type;
    return type is NamedType && types.contains(type.name.lexeme);
  }

  /// Whether [call] builds a `Provider` or a `ProviderBuilder`, or names
  /// the provider in its type arguments, as `ProviderBuilder<TasksProvider>`.
  bool _isOfProvider(AstNode? call) {
    final name = switch (call) {
      InstanceCreationExpression(:final constructorName) =>
        constructorName.type.name.lexeme,
      MethodInvocation(:final Identifier target) => target.name,
      MethodInvocation(:final methodName) => methodName.name,
      _ => null,
    };
    final arguments = switch (call) {
      InstanceCreationExpression(:final constructorName) =>
        constructorName.type.typeArguments,
      MethodInvocation(:final typeArguments) => typeArguments,
      _ => null,
    };
    return (name?.startsWith('Provider') ?? false) ||
        (arguments?.arguments.any(
              (type) => type is NamedType && types.contains(type.name.lexeme),
            ) ??
            false);
  }

  /// Whether a member read on [target] is a member of the provider, of its
  /// state, or a static member of their classes.
  bool _isRead(Expression target) =>
      _holdsProvider(target) ||
      (target is SimpleIdentifier && types.contains(target.name));

  /// Whether [expression] is the provider or its state.
  bool _holdsProvider(Expression expression) => switch (expression) {
    ParenthesizedExpression(:final expression) => _holdsProvider(expression),
    PostfixExpression(:final operand) => _holdsProvider(operand),
    AsExpression(:final expression) => _holdsProvider(expression),
    SimpleIdentifier(:final name) => _roots.contains(name),
    PrefixedIdentifier(:final prefix, :final identifier) =>
      identifier.name == 'state' && _holdsProvider(prefix),
    PropertyAccess(:final realTarget, :final propertyName) =>
      propertyName.name == 'state' && _holdsProvider(realTarget),
    MethodInvocation(:final typeArguments?) => typeArguments.arguments.any(
      (type) => type is NamedType && types.contains(type.name.lexeme),
    ),
    _ => false,
  };
}
