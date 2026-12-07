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

import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

/// The quick fix of `public_constant_used_locally`: renames the constant
/// `gap` to `_gap`, with every use of it in its file and its parts.
///
/// ```dart
/// const double _gap = 8; // was `gap`
/// SizedBox(height: _gap),
/// ```
///
/// It is not offered when the file already has a `_gap`.
final class MakeConstantPrivate extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.makeConstantPrivate',
    DartFixKindPriority.standard,
    "Rename to '{0}'",
  );
  String _private = '';

  /// The fix for the diagnostic of [context].
  MakeConstantPrivate({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  List<String> get fixArguments => <String>[_private];

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final variable = node.thisOrAncestorOfType<VariableDeclaration>();
    final element = variable?.declaredFragment?.element;
    if (variable == null || element == null) return;
    final name = variable.name.lexeme;
    final private = '_$name';
    final units = libraryResult.units;
    if (units.any((unit) => _names(unit: unit.unit, name: private))) return;
    _private = private;
    for (final unit in units) {
      final uses = _Uses(element);
      unit.unit.accept(uses);
      final offsets = <int>[
        if (unit.path == file) variable.name.offset,
        ...uses.offsets,
      ];
      if (offsets.isEmpty) continue;
      await builder.addDartFileEdit(unit.path, (builder) {
        for (final offset in offsets) {
          builder.addSimpleReplacement(
            SourceRange(offset, name.length),
            private,
          );
        }
      });
    }
  }

  /// Whether [unit] writes the identifier [name] anywhere.
  static bool _names({required CompilationUnit unit, required String name}) {
    for (
      var token = unit.beginToken;
      !token.isEof;
      token = token.next ?? unit.endToken
    ) {
      if (token.isIdentifier && token.lexeme == name) return true;
    }
    return false;
  }
}

/// The offsets of the names that read or write [element].
final class _Uses extends RecursiveAstVisitor<void> {
  final Element element;
  final List<int> offsets = <int>[];

  _Uses(this.element);

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final read = node.element;
    if (read == element ||
        (read is PropertyAccessorElement && read.variable == element)) {
      offsets.add(node.offset);
    }
    super.visitSimpleIdentifier(node);
  }
}
