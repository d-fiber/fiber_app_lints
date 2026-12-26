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
import 'package:fiber_app_lints/src/analysis/null_helpers/empty_test.dart';
import 'package:fiber_app_lints/src/analysis/null_helpers/null_helper_finding.dart';
import 'package:fiber_app_lints/src/analysis/null_helpers/null_helper_kind.dart';
import 'package:fiber_app_lints/src/analysis/null_helpers/promoted_reads.dart';
import 'package:fiber_app_lints/src/analysis/null_helpers/visible_helpers.dart';

/// Collects the findings of a unit, in the order of the code.
///
/// ```dart
/// final collector = NullHelperCollector(VisibleHelpers(fragment));
/// unit.accept(collector);
/// collector.findings;
/// ```
final class NullHelperCollector extends RecursiveAstVisitor<void> {
  /// The helpers the file sees, the only ones its findings use.
  final VisibleHelpers helpers;

  /// The findings, in the order of the code.
  final List<NullHelperFinding> findings = <NullHelperFinding>[];

  /// The collector of the findings a file seeing [helpers] has.
  NullHelperCollector(this.helpers);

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
    final isEmptyByNegation = name == 'isNotEmpty' && !right.value;
    if (!isEmptyName && !isEmptyByNegation) return null;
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
    final test = EmptyTest.of(node.rightOperand);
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
    if (PromotedReads.isAfter(value: value, end: node.end)) return null;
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
    final test = EmptyTest.of(node);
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
    if (!NullHelperFinding.helpers.contains(name.name) || !_isOwnHelper(name.element)) return null;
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
    final unnecessary = NullHelperFinding.unnecessary[name.name];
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
