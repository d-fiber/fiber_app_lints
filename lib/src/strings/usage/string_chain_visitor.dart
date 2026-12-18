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
import 'package:fiber_app_lints/src/strings/usage/string_chain.dart';
import 'package:fiber_app_lints/src/strings/usage/string_usage.dart';

/// Reports each chain starting at `S` in one Dart source, once and whole
/// (`S.common.next`, not its start `S.common` again).
///
/// `strings.S.common.next`, through one of the [importPrefixes], is reported
/// like `S.common.next`, and so is the call `S.common.title(3)` of a string
/// with variables, and `S.languageOf(Language.fr).common.next`,
/// which reads the same string in one language. `S.languageOf(...)` kept
/// whole, as `final french = S.languageOf(Language.fr);`, may read any
/// string, so it reaches them all. Comments are skipped, doc comment
/// references included, so a string named only in a comment is not used.
final class StringChainVisitor extends RecursiveAstVisitor<void> {
  /// The import prefixes of the file (`strings` for `as strings`).
  final Set<String> importPrefixes;

  /// Called with the usage of each chain met.
  final void Function(StringUsage usage) onUsage;

  /// Called with each chain met and where it stands, when given.
  final void Function(StringChain chain)? onChain;

  /// A visitor that gives each usage it meets to [onUsage], and each chain
  /// with its place to [onChain], `S` being reachable through
  /// [importPrefixes] too.
  StringChainVisitor({required this.importPrefixes, required this.onUsage, this.onChain});

  @override
  void visitComment(Comment node) {}

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    _visitChain(node);
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    _visitChain(node);
    super.visitPropertyAccess(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == _languageOf && _isLongestChain(node) && _chainFromS(node) != null) {
      onUsage(const EveryStringUsage());
    } else if (_isLongestChain(node) && _isGroupChain(node.target)) {
      final usage = StringUsage.ofChain('${_chainFromS(node.target!)}.${node.methodName.name}');
      onUsage(usage);
      _placeChain(node: node, end: node.methodName.token, usage: usage);
    }
    super.visitMethodInvocation(node);
  }

  void _visitChain(Expression node) {
    if (!_isLongestChain(node)) return;
    if (_chainFromS(node) case final chain?) {
      final usage = StringUsage.ofChain(chain);
      onUsage(usage);
      _placeChain(node: node, end: node.endToken, usage: usage);
    }
  }

  /// Gives [onChain] the chain of [node], from its start to [end], read by
  /// [usage].
  void _placeChain({required Expression node, required Token end, required StringUsage usage}) {
    final onChain = this.onChain;
    if (onChain == null) return;
    final names = <Token>[];
    for (Token? token = node.beginToken; token != null && token.offset <= end.offset; token = token.next) {
      if (token.type == TokenType.IDENTIFIER) {
        names.add(token);
      }
      if (token.type == TokenType.OPEN_PAREN && _isLanguageOfCall(names)) {
        names.removeLast();
        token = token.endGroup ?? token;
      }
    }
    final s = names.indexWhere((token) => token.lexeme == _s);
    if (s < 0 || names.length < s + 2) return;
    onChain(
      StringChain(
        usage: usage,
        offset: node.offset,
        length: end.end - node.offset,
        group: names[s + 1],
        id: names.length > s + 2 ? names[s + 2] : null,
      ),
    );
  }

  /// Whether the last of [names] are `S.languageOf`, so that the next
  /// parentheses hold its argument rather than a part of the chain.
  static bool _isLanguageOfCall(List<Token> names) =>
      names.length >= 2 && names.last.lexeme == _languageOf && names[names.length - 2].lexeme == _s;

  /// Whether [node] is not itself the start of a longer chain: `S.home` is
  /// the start of `S.home.title`, and of the call `S.home.title(3)`, which
  /// reads the string `title`.
  bool _isLongestChain(Expression node) => switch (node.parent) {
    PropertyAccess(:final target) => target != node,
    PrefixedIdentifier(:final prefix) => prefix != node,
    MethodInvocation(:final target) => target != node || !_isGroupChain(node),
    _ => true,
  };

  /// Whether [node] is a chain that stops at a group, `S.home`, so that a
  /// method called on it is a string with variables.
  bool _isGroupChain(Expression? node) =>
      node != null && (_chainFromS(node)?.split('.').length ?? 0) == _groupChainLength;

  /// The source of [node] from `S`, white space and null-aware marks
  /// removed (`S.common?.next` gives `S.common.next`), without its import
  /// prefix nor a call to `languageOf`, or `null` when [node] does not
  /// start at `S`.
  String? _chainFromS(Expression node) {
    final first = node.beginToken.lexeme;
    final isPrefixed = first != _s && importPrefixes.contains(first);
    if (first != _s && !isPrefixed) return null;
    final source = node.toSource().replaceAll(_spacingAndNullAwareMarks, '');
    final chain = isPrefixed ? source.substring(first.length + 1) : source;
    if (!chain.startsWith('$_s.')) return null;
    return _withoutLanguageOf(chain);
  }

  /// [chain] without its call to `languageOf`: `S.languageOf(x).common`
  /// gives `S.common`, and `S.languageOf(x)` alone gives `S`.
  static String _withoutLanguageOf(String chain) {
    const call = '$_s.$_languageOf(';
    if (!chain.startsWith(call)) return chain;
    var depth = 1;
    var index = call.length;
    for (; index < chain.length && depth > 0; index++) {
      if (chain[index] == '(') depth++;
      if (chain[index] == ')') depth--;
    }
    return '$_s${chain.substring(index)}';
  }
}

/// The name of the generated class of the strings.
const String _s = 'S';

/// The parts of a chain that stops at a group: `S` and the group.
const int _groupChainLength = 2;

/// The method of `S` that gives the strings in one language.
const String _languageOf = 'languageOf';

/// Any white space character, and the `?` of a null-aware access, which
/// reaches the same string as a plain one.
final RegExp _spacingAndNullAwareMarks = RegExp(r'[\s?]');
