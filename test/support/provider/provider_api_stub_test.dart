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

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:test/test.dart';

import 'provider_api_stub.dart';

/// Where `fiber_app`, which holds provider, lives, relative to this package.
const _realPackage = '../../../fiber/app';

/// The `lib/` folder of `fiber_app`.
const _lib = '$_realPackage/lib';

/// The libraries of provider, the only exports of `fiber_app` the stub
/// mirrors.
const _mirroredPrefix = 'package:fiber_app/src/state/';

/// The exported folder the rules do not depend on, the debug tooling that
/// declares `ProviderDebug`: not mirrored.
const _notMirroredPrefix = 'package:fiber_app/src/state/debug/';

/// The classes the stub declares out of the libraries of provider, because
/// an exported class uses them: `ProviderMulti`, the base of
/// `ProviderMulti2` to `ProviderMulti6`, which the real package does not
/// export, and `LogGroups` of log, the type of the `log` getter of
/// `ProviderNotifier`.
const _unexportedSupertypes = {'ProviderMulti', 'LogGroups'};

/// Fails when the public API of the real `provider` (classes,
/// extensions, typedefs and functions it exports, with their constructors,
/// parameters, fields and methods) differs from [providerApiStub].
///
/// Bodies, constructor initializers, annotations, comments, private members
/// and `@override` members are ignored, as is formatting. When this fails,
/// copy the new
/// declarations into `providerApiStub`
/// (test/support/provider_api_stub.dart), then check that the rules
/// still match the API.
void main() {
  test('the stub mirrors the public API of provider', () {
    // Arrange
    final lib = Directory(_lib);
    expect(
      lib.existsSync(),
      isTrue,
      reason: 'The real package is expected at $_realPackage.',
    );
    final stubUnit = parseString(content: providerApiStub).unit;

    // Act
    final problems = _differences(
      real: _declarationsOf(File('${lib.path}/fiber_app.dart')),
      stub: _publicDeclarations(stubUnit),
    );

    // Assert
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}

/// The public declarations of [file] and the ones it exports from the
/// libraries of provider (not the debug tooling), by name.
Map<String, String> _declarationsOf(File file) {
  final unit = _parse(file);
  final declarations = _publicDeclarations(unit);
  for (final directive in unit.directives.whereType<ExportDirective>()) {
    final source = _sourceOf(directive.uri.stringValue);
    if (source == null) continue;
    for (final MapEntry(:key, :value) in _declarationsOf(source).entries) {
      if (_isExported(directive: directive, name: key))
        declarations[key] = value;
    }
  }
  return declarations;
}

/// The file that [uri] points to, or `null` when it is outside provider or
/// not mirrored.
File? _sourceOf(String? uri) {
  if (uri == null ||
      !uri.startsWith(_mirroredPrefix) ||
      uri.startsWith(_notMirroredPrefix)) {
    return null;
  }
  return File('$_lib/${uri.substring('package:fiber_app/'.length)}');
}

/// Whether the `show` / `hide` combinators of [directive] let [name] through.
bool _isExported({required ExportDirective directive, required String name}) {
  final shown = <String>{};
  final hidden = <String>{};
  for (final combinator in directive.combinators) {
    switch (combinator) {
      case ShowCombinator(:final shownNames):
        shown.addAll(shownNames.map((n) => n.name));
      case HideCombinator(:final hiddenNames):
        hidden.addAll(hiddenNames.map((n) => n.name));
    }
  }
  return !hidden.contains(name) && (shown.isEmpty || shown.contains(name));
}

/// One line per declaration that is only in [real], only in [stub], or
/// different in both, sorted by name.
List<String> _differences({
  required Map<String, String> real,
  required Map<String, String> stub,
}) {
  final problems = <String>[];
  for (final name in {...real.keys, ...stub.keys}.toList()..sort()) {
    final realSignature = real[name];
    final stubSignature = stub[name];
    if (realSignature == null && _unexportedSupertypes.contains(name)) continue;
    if (realSignature == null) {
      problems.add('$name: in the stub, not in the real package');
    } else if (stubSignature == null) {
      problems.add('$name: exported by the real package, not in the stub');
    } else if (realSignature != stubSignature) {
      problems.add(
        '$name differs:\n  real: $realSignature\n  stub: $stubSignature',
      );
    }
  }
  return problems;
}

CompilationUnit _parse(File file) =>
    parseString(content: file.readAsStringSync(), path: file.path).unit;

/// Public top-level declarations of [unit] by name, each as a normalized
/// signature.
Map<String, String> _publicDeclarations(CompilationUnit unit) {
  final result = <String, String>{};
  for (final declaration in unit.declarations) {
    final name = _nameOf(declaration);
    if (name == null || name.startsWith('_')) continue;
    result[name] = _signature(declaration);
  }
  return result;
}

/// The name of [declaration], or null when it has none.
///
/// A class, mixin, extension, extension type, typedef or enum is named by
/// the first identifier after its keyword.
String? _nameOf(CompilationUnitMember declaration) {
  if (declaration is FunctionDeclaration) return declaration.name.lexeme;
  if (declaration is TopLevelVariableDeclaration) {
    return declaration.variables.variables.first.name.lexeme;
  }
  const keywords = {'class', 'mixin', 'extension', 'typedef', 'enum', 'type'};
  for (
    Token? token = declaration.firstTokenAfterCommentAndMetadata;
    token != null && token != declaration.endToken;
    token = token.next
  ) {
    if (keywords.contains(token.lexeme) &&
        token.next?.type == TokenType.IDENTIFIER) {
      final next = token.next;
      if (next == null) return null;
      final isExtensionType =
          token.lexeme == 'extension' && next.lexeme == 'type';
      if (!isExtensionType) return next.lexeme;
    }
  }
  return null;
}

/// The tokens of [node] without what is ignored (see [main]), joined.
String _signature(AstNode node) {
  final skipped = <_Range>[];
  node.accept(_Skipped(skipped));
  final tokens = <String>[];
  final end = node.endToken;
  final begin = node is AnnotatedNode
      ? node.firstTokenAfterCommentAndMetadata
      : node.beginToken;
  for (Token? token = begin; token != null; token = token.next) {
    final current = token;
    final isSkipped = skipped.any(
      (range) => current.offset >= range.start && current.end <= range.end,
    );
    if (!isSkipped) tokens.add(current.lexeme);
    if (current == end) break;
  }
  final buffer = StringBuffer();
  for (var index = 0; index < tokens.length; index++) {
    if (_isTrailingComma(tokens: tokens, index: index)) continue;
    buffer
      ..write(tokens[index])
      ..write(' ');
  }
  return buffer.toString().trim();
}

/// Whether the token at [index] of [tokens] is a comma that closes a list,
/// which the formatter adds or removes without changing the API.
bool _isTrailingComma({required List<String> tokens, required int index}) =>
    tokens[index] == ',' &&
    index + 1 < tokens.length &&
    const {')', '}', ']', '>'}.contains(tokens[index + 1]);

/// A source range, from [start] (inclusive) to [end] (exclusive).
final class _Range {
  /// The offset of the first character.
  final int start;

  /// The offset after the last character.
  final int end;

  /// Creates the range from [start] to [end].
  const _Range({required this.start, required this.end});
}

/// Collects the source ranges that [_signature] ignores.
final class _Skipped extends RecursiveAstVisitor<void> {
  /// The ranges skipped so far, in visiting order.
  final List<_Range> ranges;

  /// A visitor adding to [ranges].
  _Skipped(this.ranges);

  /// Skips the source of [node].
  void _skip(AstNode node) =>
      ranges.add(_Range(start: node.offset, end: node.end));

  @override
  void visitAnnotation(Annotation node) => _skip(node);

  /// Does nothing: comments are not tokens, so there is nothing to skip,
  /// and their references (`[builder]`) must not be visited.
  @override
  void visitComment(Comment node) {}

  @override
  void visitBlockFunctionBody(BlockFunctionBody node) => _skip(node);

  @override
  void visitExpressionFunctionBody(ExpressionFunctionBody node) => _skip(node);

  @override
  void visitEmptyFunctionBody(EmptyFunctionBody node) => _skip(node);

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    if (_isPrivateOrOverride(member: node, name: node.name?.lexeme))
      return _skip(node);
    final separator = node.separator;
    if (separator != null && node.initializers.isNotEmpty) {
      ranges.add(
        _Range(start: separator.offset, end: node.initializers.last.end),
      );
    }
    super.visitConstructorDeclaration(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (_isPrivateOrOverride(member: node, name: node.name.lexeme))
      return _skip(node);
    super.visitMethodDeclaration(node);
  }

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    final names = node.fields.variables.map((v) => v.name.lexeme);
    if (_isPrivateOrOverride(member: node, name: names.first))
      return _skip(node);
    for (final variable in node.fields.variables) {
      final equals = variable.equals;
      final initializer = variable.initializer;
      if (equals != null && initializer != null) {
        ranges.add(_Range(start: equals.offset, end: initializer.end));
      }
    }
    super.visitFieldDeclaration(node);
  }

  static bool _isPrivateOrOverride({
    required ClassMember member,
    required String? name,
  }) =>
      (name != null && name.startsWith('_')) ||
      member.metadata.any((a) => a.name.name == 'override');
}
