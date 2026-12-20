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

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';

/// The kinds of code the helpers of fiber_app for values that may be
/// `null` replace, one per rule.
enum NullHelperKind {
  /// `text ?? ''` and `list ?? const []`, written `.orEmpty`.
  orEmpty,

  /// `count ?? 0`, written `.orZero`.
  orZero,

  /// `text == null || text.isEmpty`, written `.isNullOrEmpty`.
  emptyCheck,

  /// `text == null || text.trim().isEmpty` and `text.trim().isEmpty`,
  /// written `.isNullOrBlank` and `.isBlank`.
  blankCheck,

  /// A helper after `?.`, which `?.` skips when the value is `null`.
  chain,

  /// A helper for a value that may be `null` read on one that cannot be.
  unnecessary,
}

/// Code of a file that a helper of fiber_app for values that may be `null`
/// writes shorter, with the text that replaces it.
final class NullHelperFinding {
  /// The library the helpers are declared in.
  static const String library = 'package:fiber_app/';

  static const Map<String, String> _unnecessary = <String, String>{
    'orEmpty': '',
    'orZero': '',
    'isNullOrEmpty': '.isEmpty',
    'isNotNullOrEmpty': '.isNotEmpty',
    'isNullOrBlank': '.isBlank',
    'isNotNullOrBlank': '.isNotBlank',
  };

  static const List<String> _helpers = <String>[
    'orEmpty',
    'orZero',
    'isNullOrEmpty',
    'isNotNullOrEmpty',
    'isNullOrBlank',
    'isNotNullOrBlank',
    'orIfBlank',
    'nullIfBlank',
  ];

  /// The rule the finding belongs to.
  final NullHelperKind kind;

  /// Where the replaced code starts.
  final int offset;

  /// How long the replaced code is.
  final int length;

  /// The code that replaces it.
  final String replacement;

  /// The code as it is written.
  final String written;

  /// A finding of [kind] for [written] at [offset], replaced by
  /// [replacement].
  const NullHelperFinding({
    required this.kind,
    required this.offset,
    required this.length,
    required this.replacement,
    required this.written,
  });

  /// Every finding of [unit], in the order of the code.
  static List<NullHelperFinding> inUnit(CompilationUnit unit) {
    final fragment = unit.declaredFragment;
    if (fragment == null) return const <NullHelperFinding>[];
    final collector = _Collector(_Helpers(fragment));
    unit.accept(collector);
    return collector.findings;
  }

  /// The finding of [kind] in [unit] at [offset] for [length], if any.
  static NullHelperFinding? at({
    required CompilationUnit unit,
    required NullHelperKind kind,
    required int offset,
    required int length,
  }) {
    for (final finding in inUnit(unit)) {
      if (finding.kind == kind && finding.offset == offset && finding.length == length) return finding;
    }
    return null;
  }
}

/// Which helpers a file sees, by the extensions of fiber_app it imports.
final class _Helpers {
  final LibraryFragment fragment;

  _Helpers(this.fragment);

  bool sees(String extension) {
    final element = fragment.scope.lookup(extension).getter;
    return element is ExtensionElement &&
        element.library.uri.toString().startsWith(NullHelperFinding.library) &&
        fragment.element.uri.toString().startsWith(NullHelperFinding.library) == false;
  }

  bool seesString() => sees('NullableStringExtension');

  bool seesBlank() => sees('StringBlankExtension');

  bool seesList() => sees('NullableListExtension');

  bool seesInt() => sees('NullableIntExtension');

  bool seesDouble() => sees('NullableDoubleExtension');
}

final class _Collector extends RecursiveAstVisitor<void> {
  final _Helpers helpers;
  final List<NullHelperFinding> findings = <NullHelperFinding>[];

  _Collector(this.helpers);

  @override
  void visitBinaryExpression(BinaryExpression node) {
    final finding = switch (node.operator.type) {
      TokenType.QUESTION_QUESTION => _fallback(node),
      TokenType.BAR_BAR || TokenType.AMPERSAND_AMPERSAND => _check(node),
      _ => null,
    };
    if (finding != null) findings.add(finding);
    super.visitBinaryExpression(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    final finding = _blank(node) ?? _helperAccess(target: node.realTarget, name: node.propertyName, node: node);
    if (finding != null) findings.add(finding);
    super.visitPropertyAccess(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    final finding = _helperAccess(target: node.prefix, name: node.identifier, node: node);
    if (finding != null) findings.add(finding);
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.realTarget;
    final finding = target == null ? null : _helperAccess(target: target, name: node.methodName, node: node);
    if (finding != null) findings.add(finding);
    super.visitMethodInvocation(node);
  }

  NullHelperFinding? _fallback(BinaryExpression node) {
    if (node.inConstantContext) return null;
    final left = node.leftOperand;
    final right = node.rightOperand;
    if (left is BinaryExpression && left.operator.type == TokenType.QUESTION_QUESTION) return null;
    final nullAwareCheck = _nullAwareCheck(node);
    if (nullAwareCheck != null) return nullAwareCheck;
    final type = left.staticType;
    if (type == null || type.nullabilitySuffix != NullabilitySuffix.question) return null;
    if (type.isDartCoreString && _isEmptyString(right) && helpers.seesString()) {
      return _replace(node: node, kind: NullHelperKind.orEmpty, text: '${_receiver(left)}.orEmpty');
    }
    if (type.isDartCoreList && right is ListLiteral && right.constKeyword != null && right.elements.isEmpty) {
      if (!helpers.seesList()) return null;
      return _replace(node: node, kind: NullHelperKind.orEmpty, text: '${_receiver(left)}.orEmpty');
    }
    final isZero = (right is IntegerLiteral && right.value == 0) || (right is DoubleLiteral && right.value == 0);
    if (!isZero) return null;
    final isInt = type.isDartCoreInt && right is IntegerLiteral && helpers.seesInt();
    final isDouble = type.isDartCoreDouble && helpers.seesDouble();
    if (!isInt && !isDouble) return null;
    return _replace(node: node, kind: NullHelperKind.orZero, text: '${_receiver(left)}.orZero');
  }

  /// `text?.isEmpty ?? true` and its kin.
  NullHelperFinding? _nullAwareCheck(BinaryExpression node) {
    final left = node.leftOperand;
    final right = node.rightOperand;
    if (left is! PropertyAccess || right is! BooleanLiteral) return null;
    final name = left.propertyName.name;
    final isEmptyName = name == 'isEmpty' && right.value;
    final isNotEmptyName = name == 'isNotEmpty' && !right.value;
    if (!isEmptyName && !isNotEmptyName) return null;
    final target = left.target;
    if (left.isNullAware && target != null) {
      final type = target.staticType;
      if (type == null || _chainIsNullAware(target)) return null;
      if (!_hasEmptyHelper(type)) return null;
      final helper = isEmptyName ? 'isNullOrEmpty' : 'isNotNullOrEmpty';
      return _replace(node: node, kind: NullHelperKind.emptyCheck, text: '${_receiver(target)}.$helper');
    }
    if (target is MethodInvocation && target.isNullAware && target.methodName.name == 'trim') {
      final value = target.target;
      if (value == null || target.argumentList.arguments.isNotEmpty || _chainIsNullAware(value)) return null;
      final type = value.staticType;
      if (type == null || !type.isDartCoreString || !helpers.seesString()) return null;
      final helper = isEmptyName ? 'isNullOrBlank' : 'isNotNullOrBlank';
      return _replace(node: node, kind: NullHelperKind.blankCheck, text: '${_receiver(value)}.$helper');
    }
    return null;
  }

  /// `text == null || text.isEmpty` and its kin.
  NullHelperFinding? _check(BinaryExpression node) {
    final isOr = node.operator.type == TokenType.BAR_BAR;
    final left = node.leftOperand;
    final nullCheck = left is BinaryExpression && left.operator.type == node.operator.type ? left.rightOperand : left;
    final value = _comparedToNull(check: nullCheck, isEqual: isOr);
    if (value == null) return null;
    final test = _emptyTest(node.rightOperand);
    if (test == null || _stripBang(test.value).toSource() != value.toSource()) return null;
    if (test.isEmpty != isOr) return null;
    final type = value.staticType;
    if (type == null || type.nullabilitySuffix != NullabilitySuffix.question) return null;
    final String helper;
    final NullHelperKind kind;
    if (test.isTrimmed) {
      if (!type.isDartCoreString || !helpers.seesString()) return null;
      helper = isOr ? 'isNullOrBlank' : 'isNotNullOrBlank';
      kind = NullHelperKind.blankCheck;
    } else {
      if (!_hasEmptyHelper(type)) return null;
      helper = isOr ? 'isNullOrEmpty' : 'isNotNullOrEmpty';
      kind = NullHelperKind.emptyCheck;
    }
    if (_isPromotedAfter(value: value, end: node.end)) return null;
    final offset = nullCheck.offset;
    return NullHelperFinding(
      kind: kind,
      offset: offset,
      length: node.end - offset,
      replacement: '${_receiver(value)}.$helper',
      written: node.toSource().substring(offset - node.offset),
    );
  }

  /// `text.trim().isEmpty` on a text that cannot be `null`.
  NullHelperFinding? _blank(PropertyAccess node) {
    if (node.isNullAware) return null;
    final test = _emptyTest(node);
    if (test == null || !test.isTrimmed) return null;
    final value = test.value;
    final type = value.staticType;
    if (type == null || !type.isDartCoreString || type.nullabilitySuffix != NullabilitySuffix.none) return null;
    if (_chainIsNullAware(value) || !helpers.seesBlank()) return null;
    if (_followsNullCheck(node: node, value: value)) return null;
    final helper = test.isEmpty ? 'isBlank' : 'isNotBlank';
    return _replace(node: node, kind: NullHelperKind.blankCheck, text: '${_receiver(value)}.$helper');
  }

  /// Whether [node] is the second half of `value == null || …` or
  /// `value != null && …`, which [_check] reports or leaves alone.
  static bool _followsNullCheck({required Expression node, required Expression value}) {
    final parent = node.parent;
    if (parent is! BinaryExpression || parent.rightOperand != node) return false;
    final isOr = parent.operator.type == TokenType.BAR_BAR;
    if (!isOr && parent.operator.type != TokenType.AMPERSAND_AMPERSAND) return false;
    final left = parent.leftOperand;
    final nullCheck = left is BinaryExpression && left.operator.type == parent.operator.type ? left.rightOperand : left;
    final checked = _comparedToNull(check: nullCheck, isEqual: isOr);
    return checked != null && checked.toSource() == _stripBang(value).toSource();
  }

  /// A helper read after `?.`, or on a value that cannot be `null`.
  NullHelperFinding? _helperAccess({
    required Expression target,
    required SimpleIdentifier name,
    required AstNode node,
  }) {
    if (!NullHelperFinding._helpers.contains(name.name) || !_isOwnHelper(name.element)) return null;
    if (node is PropertyAccess && node.isNullAware) return null;
    if (node is MethodInvocation && node.isNullAware) return null;
    if (_chainIsNullAware(target)) {
      final source = node.toSource();
      final targetSource = target.toSource();
      return NullHelperFinding(
        kind: NullHelperKind.chain,
        offset: target.offset,
        length: target.length,
        replacement: '($targetSource)',
        written: source,
      );
    }
    final type = target.staticType;
    final unnecessary = NullHelperFinding._unnecessary[name.name];
    if (type == null || unnecessary == null || type.nullabilitySuffix != NullabilitySuffix.none) return null;
    if (unnecessary.startsWith('.is') && unnecessary.contains('Blank') && !helpers.seesBlank()) return null;
    return NullHelperFinding(
      kind: NullHelperKind.unnecessary,
      offset: node.offset,
      length: node.length,
      replacement: '${target.toSource()}$unnecessary',
      written: node.toSource(),
    );
  }

  bool _isOwnHelper(Element? element) {
    final owner = element?.enclosingElement;
    return owner is ExtensionElement && owner.library.uri.toString().startsWith(NullHelperFinding.library);
  }

  bool _hasEmptyHelper(DartType type) =>
      (type.isDartCoreString && helpers.seesString()) || (type.isDartCoreList && helpers.seesList());

  static bool _isEmptyString(Expression expression) => expression is SimpleStringLiteral && expression.value.isEmpty;

  static Expression? _comparedToNull({required Expression check, required bool isEqual}) {
    if (check is! BinaryExpression) return null;
    final expected = isEqual ? TokenType.EQ_EQ : TokenType.BANG_EQ;
    if (check.operator.type != expected) return null;
    final left = check.leftOperand;
    final right = check.rightOperand;
    final value = right is NullLiteral ? left : (left is NullLiteral ? right : null);
    return value != null && _isStable(value) ? value : null;
  }

  static _EmptyTest? _emptyTest(Expression expression) {
    if (expression is! PropertyAccess && expression is! PrefixedIdentifier) return null;
    final name = switch (expression) {
      PropertyAccess(:final propertyName) => propertyName.name,
      PrefixedIdentifier(:final identifier) => identifier.name,
      _ => '',
    };
    if (name != 'isEmpty' && name != 'isNotEmpty') return null;
    final target = switch (expression) {
      PropertyAccess(:final target) => target,
      PrefixedIdentifier(:final prefix) => prefix,
      _ => null,
    };
    if (target == null || (expression is PropertyAccess && expression.isNullAware)) return null;
    if (target is MethodInvocation && target.methodName.name == 'trim') {
      final trimmed = target.target;
      if (trimmed == null || target.isNullAware || target.argumentList.arguments.isNotEmpty) return null;
      return _EmptyTest(value: trimmed, isEmpty: name == 'isEmpty', isTrimmed: true);
    }
    return _EmptyTest(value: target, isEmpty: name == 'isEmpty', isTrimmed: false);
  }

  static Expression _stripBang(Expression expression) =>
      expression is PostfixExpression && expression.operator.type == TokenType.BANG ? expression.operand : expression;

  /// Whether [expression] reads the same value twice: a variable, or a
  /// chain of getters on one.
  static bool _isStable(Expression expression) => switch (expression) {
    SimpleIdentifier() => true,
    PrefixedIdentifier() => true,
    PropertyAccess(:final target, :final isNullAware) => !isNullAware && target != null && _isStable(target),
    ThisExpression() => true,
    _ => false,
  };

  /// Whether the code after [end], in the same function, reads [value] as
  /// a value that cannot be `null`, which only the check made it.
  static bool _isPromotedAfter({required Expression value, required int end}) {
    final body = value.thisOrAncestorOfType<FunctionBody>();
    final scope = body ?? value.thisOrAncestorOfType<CompilationUnit>();
    if (scope == null) return false;
    final finder = _PromotedReads(source: value.toSource(), after: end);
    scope.accept(finder);
    return finder.isFound;
  }

  /// Whether [expression] ends a chain that a `?.` cuts short.
  static bool _chainIsNullAware(Expression expression) => switch (expression) {
    PropertyAccess(:final isNullAware, :final target) => isNullAware || (target != null && _chainIsNullAware(target)),
    MethodInvocation(:final isNullAware, :final target) => isNullAware || (target != null && _chainIsNullAware(target)),
    IndexExpression(:final isNullAware, :final target) => isNullAware || (target != null && _chainIsNullAware(target)),
    PostfixExpression(:final operand, :final operator) => operator.type == TokenType.BANG && _chainIsNullAware(operand),
    _ => false,
  };

  /// [expression] as the receiver of a helper, in parentheses unless it
  /// already binds tighter than a member access.
  static String _receiver(Expression expression) {
    final source = expression.toSource();
    final isTight = switch (expression) {
      SimpleIdentifier() || PrefixedIdentifier() || ParenthesizedExpression() || Literal() || ThisExpression() => true,
      PropertyAccess() ||
      MethodInvocation() ||
      IndexExpression() ||
      FunctionExpressionInvocation() => !_chainIsNullAware(expression),
      PostfixExpression(:final operator) => operator.type == TokenType.BANG && !_chainIsNullAware(expression),
      _ => false,
    };
    return isTight ? source : '($source)';
  }

  static NullHelperFinding _replace({required Expression node, required NullHelperKind kind, required String text}) =>
      NullHelperFinding(
        kind: kind,
        offset: node.offset,
        length: node.length,
        replacement: text,
        written: node.toSource(),
      );
}

/// What `isEmpty` or `isNotEmpty` is read on, and whether after `trim()`.
final class _EmptyTest {
  final Expression value;
  final bool isEmpty;
  final bool isTrimmed;

  const _EmptyTest({required this.value, required this.isEmpty, required this.isTrimmed});
}

/// Finds a read of a value, after an offset, whose type cannot be `null`.
final class _PromotedReads extends RecursiveAstVisitor<void> {
  final String source;
  final int after;
  bool isFound = false;

  _PromotedReads({required this.source, required this.after});

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) => _check(node);

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    _check(node);
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    _check(node);
    super.visitPropertyAccess(node);
  }

  void _check(Expression node) {
    if (isFound || node.offset < after || node.toSource() != source) return;
    final parent = node.parent;
    if (parent is AssignmentExpression && parent.leftHandSide == node) return;
    final type = node.staticType;
    if (type != null && type.nullabilitySuffix == NullabilitySuffix.none) isFound = true;
  }
}
