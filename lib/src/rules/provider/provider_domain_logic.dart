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
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/rules/base/file_scope.dart';
import 'package:fiber_app_lints/src/rules/base/scoped_rule.dart';
import 'package:fiber_lint/rule_kit.dart';
import 'package:path/path.dart' as p;

/// A warning on a rule of the business computed in a provider: a pattern
/// that validates a format, a formula of `dart:math`, a checksum, or a
/// price set by a constant of the app.
///
/// The provider turns what the services know into what the screen shows.
/// A rule of the business written there is not tested with its service,
/// is copied by the next screen that needs it, and drifts from the copy
/// the service already has, as a distance computed with another formula:
///
/// ```dart
/// // nearby_stores_provider.dart
/// double _metersBetween({required Position from, required Position to}) { ... math.asin(math.sqrt(a)) ... }
///
/// // location_service.dart
/// Length distanceTo(Position position);
/// ```
///
/// What is reported, one warning for each function, method or getter of
/// the file of a provider:
///
/// - a `RegExp` anchored at both ends, `^...$`, which validates a format,
///   such as an e-mail address;
/// - two functions of `dart:math` among `sin`, `cos`, `tan`, `asin`,
///   `acos`, `atan`, `atan2`, `sqrt`, `pow`, `exp` and `log`, a formula;
/// - a loop that accumulates with two compound assignments, next to a
///   `%` by a number, a checksum such as Luhn;
/// - a comparison or a computation with a constant of the app named after
///   money (`cents`, `fee`, `price`, `tax`, `discount`, `shipping`), a
///   price such as the fee of a delivery.
///
/// What prepares a text or a value for the screen is not reported: a
/// ratio for a bar, a `Format`, a count, `math.min` and `math.max`, a
/// `RegExp` that splits a text. The message names the service the result
/// belongs to: the one whose folder declares the types the function
/// reads, or else the services the provider reads.
final class ProviderDomainLogic extends ScopedRule {
  /// The functions of `dart:math` that make a formula.
  static const Set<String> formulas = <String>{
    'sin',
    'cos',
    'tan',
    'asin',
    'acos',
    'atan',
    'atan2',
    'sqrt',
    'pow',
    'exp',
    'log',
  };

  /// The words that name an amount of money, in lower case.
  static final RegExp money = RegExp('cents|fee|price|tax|discount|shipping', caseSensitive: false);

  /// The diagnostic: `{0}` is the function, `{1}` what it computes, `{2}`
  /// the service it belongs to.
  static const LintCode code = LintCode(
    'provider_domain_logic',
    "'{0}' computes {1} in the app.",
    correctionMessage: 'Move it to {2}, and read the result from there.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  ProviderDomainLogic()
    : super(
        code: code,
        scope: FileScope.outsideTests,
        description: 'A rule of the business lives in a service, not a provider.',
      );

  @override
  void registerIn({required RuleVisitorRegistry registry, required RuleContext context}) =>
      registry.addCompilationUnit(this, _Visitor(rule: this, context: context));

  /// What [body] computes that belongs to a service, or `null`.
  static String? logicOf(FunctionBody body) {
    final scan = _Scan();
    body.accept(scan);
    if (scan.isValidation) return 'a validation pattern';
    if (scan.formulas.length >= 2) return 'a formula (${scan.formulas.join(', ')})';
    if (scan.isChecksum && scan.isModuloByNumber) return 'a checksum';
    if (scan.isPricing) return 'a price';
    return null;
  }
}

/// What a function body computes.
final class _Scan extends RecursiveAstVisitor<void> {
  static const Set<String> _accumulations = <String>{'+=', '-=', '*=', '~/=', '%='};
  bool isValidation = false;
  bool isChecksum = false;
  bool isModuloByNumber = false;
  bool isPricing = false;
  final List<String> formulas = <String>[];

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final type = node.constructorName.type.element;
    final pattern = node.argumentList.arguments.firstOrNull;
    if (type?.name == 'RegExp' &&
        type?.library?.uri.toString() == 'dart:core' &&
        pattern is SimpleStringLiteral &&
        pattern.value.startsWith('^') &&
        pattern.value.endsWith(r'$')) {
      isValidation = true;
    }
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final element = node.methodName.element;
    final name = node.methodName.name;
    if (element is TopLevelFunctionElement &&
        element.library.uri.toString() == 'dart:math' &&
        ProviderDomainLogic.formulas.contains(name) &&
        !formulas.contains(name)) {
      formulas.add(name);
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitBinaryExpression(BinaryExpression node) {
    final operator = node.operator.type;
    if (operator == TokenType.PERCENT && node.rightOperand is IntegerLiteral) isModuloByNumber = true;
    if ((operator.isRelationalOperator || operator.isAdditiveOperator || operator.isMultiplicativeOperator) &&
        (_isMoneyConstant(node.leftOperand) || _isMoneyConstant(node.rightOperand))) {
      isPricing = true;
    }
    super.visitBinaryExpression(node);
  }

  @override
  void visitForStatement(ForStatement node) {
    _checkLoop(node.body);
    super.visitForStatement(node);
  }

  @override
  void visitWhileStatement(WhileStatement node) {
    _checkLoop(node.body);
    super.visitWhileStatement(node);
  }

  @override
  void visitDoStatement(DoStatement node) {
    _checkLoop(node.body);
    super.visitDoStatement(node);
  }

  void _checkLoop(Statement body) {
    final counter = _AccumulationCount();
    body.accept(counter);
    if (counter.count >= 2) isChecksum = true;
  }

  static bool _isMoneyConstant(Expression expression) {
    final element = switch (expression.unParenthesized) {
      Identifier(:final element) => element,
      PropertyAccess(:final propertyName) => propertyName.element,
      _ => null,
    };
    if (element is! GetterElement) return false;
    final variable = element.variable;
    final type = variable.type;
    return variable.isConst &&
        (variable.isStatic || variable.enclosingElement is LibraryElement) &&
        (type.isDartCoreInt || type.isDartCoreDouble || type.isDartCoreNum || _isMoney(type)) &&
        ProviderDomainLogic.money.hasMatch(variable.name ?? '');
  }

  static bool _isMoney(DartType type) =>
      type is InterfaceType && (type.element.name == 'Money' || type.element.name == 'Cost');

  static bool isAccumulation(AssignmentExpression node) => _accumulations.contains(node.operator.lexeme);
}

/// The compound assignments of a loop body, such as `sum += digit`.
final class _AccumulationCount extends RecursiveAstVisitor<void> {
  int count = 0;

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    if (_Scan.isAccumulation(node)) count++;
    super.visitAssignmentExpression(node);
  }
}

/// Reports the functions that break [ProviderDomainLogic].
final class _Visitor extends RuleVisitor<ProviderDomainLogic> {
  _Visitor({required super.rule, required super.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    final path = file == null ? null : FeatureFolder.pathInPackage(file);
    if (path == null || !path.startsWith('${FeatureFolder.features}/') || !path.endsWith(ProviderFile.suffix)) return;
    final services = _servicesOf(node);
    for (final declaration in node.declarations) {
      switch (declaration) {
        case FunctionDeclaration(:final name, :final functionExpression):
          _check(name: name, body: functionExpression.body, services: services);
        case ClassDeclaration(:final body):
          _checkMembers(members: body.members, services: services);
        case ExtensionDeclaration(:final body):
          _checkMembers(members: body.members, services: services);
        case EnumDeclaration(:final body):
          _checkMembers(members: body.members, services: services);
        case MixinDeclaration(:final body):
          _checkMembers(members: body.members, services: services);
        default:
          break;
      }
    }
  }

  void _checkMembers({required List<ClassMember> members, required List<InterfaceElement> services}) {
    for (final member in members) {
      if (member is MethodDeclaration) _check(name: member.name, body: member.body, services: services);
    }
  }

  void _check({required Token name, required FunctionBody body, required List<InterfaceElement> services}) {
    final logic = ProviderDomainLogic.logicOf(body);
    if (logic == null) return;
    rule.reportAtToken(
      name,
      arguments: <Object>[
        name.lexeme,
        logic,
        _placeOf(body: body, services: services),
      ],
    );
  }

  /// The service [body] belongs to, said for the message.
  static String _placeOf({required FunctionBody body, required List<InterfaceElement> services}) {
    final read = _ReadTypes();
    body.parent?.accept(read);
    final owners = <InterfaceElement>[
      for (final service in services)
        if (read.folders.contains(_folderOf(service))) service,
    ];
    final candidates = owners.isNotEmpty ? owners : services;
    final names = candidates.map((service) => service.name ?? '').toList();
    if (names.isEmpty) return 'a method of the service that owns this data';
    if (names.length == 1) return 'a method of ${names.single}';
    return 'a method of the service that owns it, ${names.sublist(0, names.length - 1).join(', ')} or ${names.last}';
  }

  /// The services [unit] reads, as `Services.location.location`.
  static List<InterfaceElement> _servicesOf(CompilationUnit unit) {
    final finder = _ServiceReads();
    unit.accept(finder);
    return finder.services;
  }

  static String? _folderOf(Element element) {
    final path = element.library?.firstFragment.source.fullName;
    return path == null ? null : p.basename(p.dirname(path));
  }
}

/// The folders of the libraries that declare the types a function reads.
final class _ReadTypes extends RecursiveAstVisitor<void> {
  final Set<String> folders = <String>{};

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final type = node.staticType;
    if (type is InterfaceType) {
      final folder = _Visitor._folderOf(type.element);
      if (folder != null) folders.add(folder);
    }
    super.visitSimpleIdentifier(node);
  }
}

/// The services a file reads through `Services.<group>.<service>`, the
/// classes whose name ends with `Service`.
final class _ServiceReads extends RecursiveAstVisitor<void> {
  final List<InterfaceElement> services = <InterfaceElement>[];

  @override
  void visitPropertyAccess(PropertyAccess node) {
    final target = node.realTarget;
    final type = node.staticType;
    if (target is PrefixedIdentifier &&
        target.prefix.name == 'Services' &&
        type is InterfaceType &&
        (type.element.name ?? '').endsWith('Service') &&
        !services.contains(type.element)) {
      services.add(type.element);
    }
    super.visitPropertyAccess(node);
  }
}
