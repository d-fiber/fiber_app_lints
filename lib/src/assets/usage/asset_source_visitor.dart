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
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:fiber_app_lints/src/assets/tree/model/asset_chain.dart';

/// What one Dart source says about the assets: the `Assets` chains it
/// reaches and the paths it writes.
///
/// Comments, doc comments included, are left out, so commented code does
/// not count as a use.
final class AssetSourceVisitor extends RecursiveAstVisitor<void> {
  /// The longest `Assets` chains of the source, without their import
  /// prefix: `Assets.images.logo`, not its start `Assets.images` again.
  final List<AssetChain> chains = [];

  /// The texts of the source, adjacent strings joined.
  final List<String> texts = [];

  /// The starts of the interpolated texts that hold a `/`
  /// (`assets/images/` for `'assets/images/$name.png'`).
  final List<String> pathStarts = [];

  /// The ends of the interpolated texts from their last `/` on
  /// (`/logo.png` for `'$folder/logo.png'`).
  final List<String> pathEnds = [];

  @override
  void visitComment(Comment node) {}

  @override
  void visitAdjacentStrings(AdjacentStrings node) {
    if (node.stringValue case final String text) {
      texts.add(text);
    }
    super.visitAdjacentStrings(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    _addChain(node);
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    _addChain(node);
    super.visitPropertyAccess(node);
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    texts.add(node.value);
    super.visitSimpleStringLiteral(node);
  }

  @override
  void visitStringInterpolation(StringInterpolation node) {
    final elements = node.elements;
    if (elements.firstOrNull case final InterpolationString start
        when elements.length > 1 && start.value.contains('/')) {
      pathStarts.add(start.value);
    }
    if (elements.lastOrNull case final InterpolationString end
        when elements.length > 1 && end.value.contains('/')) {
      pathEnds.add(end.value.substring(end.value.lastIndexOf('/')));
    }
    super.visitStringInterpolation(node);
  }

  /// Adds [node] to [chains] when it is the longest `Assets` chain of its
  /// expression, behind an import prefix (`gen.Assets.images.logo`) or not.
  void _addChain(Expression node) {
    final isLongest = switch (node.parent) {
      PropertyAccess(:final target) => target != node,
      PrefixedIdentifier(:final prefix) => prefix != node,
      _ => true,
    };
    if (!isLongest) return;
    final source = node.toSource().replaceAll(_space, '');
    if (_chainStart.firstMatch(source) case final match?) {
      chains.add(
        AssetChain(source.substring(match.end - '${AssetChain.root}.'.length)),
      );
    }
  }
}

/// Any white space character.
final RegExp _space = RegExp(r'\s');

/// The start of an `Assets` chain, behind an import prefix or not:
/// `Assets.` or `gen.Assets.`.
final RegExp _chainStart = RegExp(r'^(?:[A-Za-z_$][\w$]*\.)?Assets\.');
