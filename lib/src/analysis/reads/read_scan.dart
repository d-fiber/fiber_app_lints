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
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_app_lints/src/analysis/reads/build_time_closure.dart';
import 'package:fiber_app_lints/src/analysis/reads/getter_chain.dart';
import 'package:fiber_app_lints/src/analysis/reads/read_path.dart';
import 'package:fiber_app_lints/src/analysis/types/type_predicates.dart';

/// Tells whether an identifier refers to the notifier being scanned.
typedef NotifierReference = bool Function(SimpleIdentifier identifier);

/// What a builder reads of the notifier at build time, as found by
/// [scanReads].
final class ReadScan {
  /// The getter chains read at build time.
  final List<ReadPath> paths = [];

  /// The methods called directly on the notifier at build time whose result
  /// is used (`Text(provider.format())`).
  final List<MethodInvocation> calls = [];

  /// Whether the notifier escaped: passed as an argument, assigned to a
  /// variable, or a method called directly on it.
  ///
  /// When it did, what the builder reads cannot be known.
  bool hasEscaped = false;

  /// Whether the notifier escaped in another way than a method call that
  /// gives a value: passed as an argument, assigned to a variable, or a
  /// method that gives nothing called on it.
  bool hasEscapedOutsideCalls = false;
}

/// What [body] reads of the notifier while the widget builds. An identifier
/// is the notifier when [isNotifier] returns true for it.
///
/// Callbacks that run later (`onPressed`, dialogs, routes), builders that
/// rebuild on their own (`ProviderBuilder`, `StreamBuilder`) and `initial...`
/// arguments, read once by design, are left out.
///
/// ```dart
/// final scan = scanReads(
///   body: builder.body,
///   isNotifier: (id) => id.element == parameter,
/// );
/// scan.paths; // p.state.title, p.count
/// ```
ReadScan scanReads({
  required AstNode body,
  required NotifierReference isNotifier,
}) {
  final scan = ReadScan();
  body.accept(_ReadVisitor(isNotifier: isNotifier, scan: scan));
  return scan;
}

/// The identifiers that refer to the notifier of a `ProviderBuilder<T>`
/// closure: its [parameter], or any other parameter or local variable of
/// type [type] (typically the `provider` parameter of the enclosing
/// `Provider.builder`).
NotifierReference refersToConsumerNotifier({
  required FormalParameterElement parameter,
  required InterfaceType? type,
}) {
  return (identifier) {
    final element = identifier.element;
    if (element == parameter) return true;
    if (type == null) return false;
    return switch (element) {
      FormalParameterElement(type: final InterfaceType declared) ||
      LocalVariableElement(
        type: final InterfaceType declared,
      ) => declared.element == type.element,
      _ => false,
    };
  };
}

/// Records in [scan] the build-time reads of the notifier.
final class _ReadVisitor extends RecursiveAstVisitor<void> {
  /// Tells whether an identifier refers to the notifier.
  final NotifierReference isNotifier;

  /// The reads found so far.
  final ReadScan scan;

  /// A visitor recording in [scan] the uses of the identifiers that
  /// [isNotifier] accepts.
  _ReadVisitor({required this.isNotifier, required this.scan});

  @override
  void visitNamedArgument(NamedArgument node) {
    if (node.name.lexeme.startsWith('initial')) return;
    super.visitNamedArgument(node);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (!runsAtBuildTime(node)) return;
    super.visitFunctionExpression(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!isNotifier(node)) return;
    if (node.inDeclarationContext()) return;
    final path = readPathFrom(node);
    if (path != null) {
      scan.paths.add(path);
    } else {
      _recordOtherUse(node);
    }
  }

  /// Records a use of the notifier [node] that reads no getter: a method
  /// call, a tear-off, or the notifier passed or assigned somewhere.
  void _recordOtherUse(SimpleIdentifier node) {
    switch (node.parent) {
      case final MethodInvocation call when call.target == node:
        scan.hasEscaped = true;
        if (_returnsReadValue(call)) {
          scan.calls.add(call);
        } else {
          scan.hasEscapedOutsideCalls = true;
        }
      case PrefixedIdentifier() || PropertyAccess():
        // A method tear-off (`onPressed: provider.increment`) reads nothing.
        break;
      default:
        scan.hasEscaped = true;
        scan.hasEscapedOutsideCalls = true;
    }
  }
}

/// Whether the result of [call] is a value the widget shows, not `void`, a
/// `FutureOr` or a listenable.
bool _returnsReadValue(MethodInvocation call) {
  final type = call.staticType;
  return type != null &&
      type is! VoidType &&
      !type.isDartAsyncFutureOr &&
      !isListenableType(type);
}
