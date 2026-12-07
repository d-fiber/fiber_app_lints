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
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/notifier/unstored_listen.dart';
import 'package:fiber_app_lints/src/fixes/leading_indent.dart';

/// The quick fix of `unstored_subscription`: adds `.store(this)`, so the
/// subscription is cancelled when the notifier is disposed.
///
/// ```dart
/// stream.listen(f);            // stream.listen(f).store(this);
/// stream.listen(f).onDone(g);  // stream.listen(f)..onDone(g)..store(this);
/// ```
///
/// It is not offered where `this` cannot be used, such as a constructor
/// initializer.
final class AddStore extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind(
    'provider.fix.addStore',
    DartFixKindPriority.standard,
    "Add '.store(this)'",
  );

  /// The fix for the diagnostic of [context].
  AddStore({required super.context});

  @override
  CorrectionApplicability get applicability =>
      CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final listen = node.thisOrAncestorOfType<MethodInvocation>();
    if (listen == null) return;
    final unstored = UnstoredListen.of(listen);
    if (unstored == null || !_isThisAvailable(listen)) return;
    final voidCall = unstored.voidCall;
    if (voidCall != null) {
      await _cascadeVoidCall(
        builder: builder,
        unstored: unstored,
        voidCall: voidCall,
      );
    } else {
      await _appendStore(builder: builder, unstored: unstored);
    }
  }

  /// Turns `x.listen(f).onDone(g)` into `x.listen(f)..onDone(g)..store(this)`.
  ///
  /// Does nothing when the subscription is already in a cascade or the call
  /// is null-aware.
  Future<void> _cascadeVoidCall({
    required ChangeBuilder builder,
    required UnstoredListen unstored,
    required MethodInvocation voidCall,
  }) async {
    final operator = voidCall.operator;
    if (unstored.subscription is CascadeExpression ||
        unstored.listen.isCascaded ||
        operator == null ||
        operator.type != TokenType.PERIOD) {
      return;
    }
    await builder.addDartFileEdit(file, (builder) {
      builder
        ..addSimpleReplacement(
          SourceRange(operator.offset, operator.length),
          '..',
        )
        ..addSimpleInsertion(
          voidCall.end,
          '${_separator(operator)}..store(this)',
        );
    });
  }

  /// Appends `.store(this)` to the subscription, or `..store(this)` when it
  /// is a cascade.
  Future<void> _appendStore({
    required ChangeBuilder builder,
    required UnstoredListen unstored,
  }) async {
    final subscription = unstored.subscription;
    final listen = unstored.listen;
    final String text;
    if (subscription is CascadeExpression) {
      final operator = _cascadeOperator(subscription.cascadeSections.last);
      text = '${operator == null ? '' : _separator(operator)}..store(this)';
    } else {
      final operator = listen.operator;
      final separator =
          operator != null &&
              identical(subscription, listen) &&
              operator.type == TokenType.PERIOD
          ? _separator(operator)
          : '';
      text = '$separator.store(this)';
    }
    final declaration = _lostLocal(subscription);
    await builder.addDartFileEdit(file, (builder) {
      if (declaration != null) {
        builder.addDeletion(
          SourceRange(
            declaration.offset,
            subscription.offset - declaration.offset,
          ),
        );
      }
      builder.addSimpleInsertion(subscription.end, text);
    });
  }

  /// The statement `final s = ` of a local that holds [subscription] and
  /// nothing reads: the fix drops it, as `.store(this)` gives nothing back.
  VariableDeclarationStatement? _lostLocal(Expression subscription) {
    final variable = subscription.parent;
    final list = variable?.parent;
    final statement = list?.parent;
    return variable is VariableDeclaration &&
            list is VariableDeclarationList &&
            list.variables.length == 1 &&
            statement is VariableDeclarationStatement
        ? statement
        : null;
  }

  /// A new line with the indentation of [operator] when it starts a line,
  /// or an empty string.
  String _separator(Token operator) {
    final indent = leadingIndent(
      content: unitResult.content,
      offset: operator.offset,
    );
    return indent == null ? '' : '\n$indent';
  }
}

/// The leading `..` / `?..` of the cascade section [section].
Token? _cascadeOperator(Expression section) {
  for (Expression? expression = section; expression != null;) {
    switch (expression) {
      case MethodInvocation(:final target, :final operator):
        if (target == null) return operator;
        expression = target;
      case PropertyAccess(:final target, :final operator):
        if (target == null) return operator;
        expression = target;
      case IndexExpression(:final target, :final period):
        if (target == null) return period;
        expression = target;
      case AssignmentExpression(:final leftHandSide):
        expression = leftHandSide;
      default:
        return null;
    }
  }
  return null;
}

/// Whether `this` can be used at [node]: not in a constructor initializer
/// list, nor in the initializer of a non-`late` field.
bool _isThisAvailable(AstNode node) {
  for (
    var ancestor = node.parent;
    ancestor != null;
    ancestor = ancestor.parent
  ) {
    switch (ancestor) {
      case ConstructorInitializer():
        return false;
      case FieldDeclaration(:final fields):
        return fields.isLate;
      case FunctionBody() when ancestor.parent is! FunctionExpression:
        // The body of a method or a constructor.
        return true;
      case CompilationUnit():
        return false;
    }
  }
  return false;
}
