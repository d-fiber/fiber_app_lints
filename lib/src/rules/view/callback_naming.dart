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
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';

/// A warning on a callback of a widget whose name does not start with
/// `on`: a callback is named after the event that runs it.
///
/// The call then reads as what happens, `TaskTile(onRemove: ...)`, and a
/// callback is told apart at a glance from a value or a builder.
///
/// Bad, then good:
///
/// ```dart
/// final class TaskTile extends StatelessWidget {
///   final void Function() remove;
/// }
///
/// final class TaskTile extends StatelessWidget {
///   final void Function() onRemove;
/// }
/// ```
///
/// A callback is a field of function type that gives nothing back: `void`,
/// `Future<void>` or `FutureOr<void>`. A function that gives a value, such
/// as a `builder` or a `validator`, is not an event and keeps its name.
final class CallbackNaming extends AnalysisRule {
  /// The diagnostic: `{0}` is the name, `{1}` the name expected.
  static const LintCode code = LintCode(
    'callback_naming',
    "The callback '{0}' does not start with 'on'.",
    correctionMessage: "Name it after the event that runs it, such as '{1}'.",
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  CallbackNaming()
    : super(
        name: 'callback_naming',
        description: 'A callback of a widget is named on<Event>.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addFieldDeclaration(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the fields that break [CallbackNaming].
final class _Visitor extends SimpleAstVisitor<void> {
  static final RegExp _event = RegExp('^_?on[A-Z0-9]');
  final CallbackNaming rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    final path = context.currentUnit?.file.path ?? '';
    if (path.endsWith('.g.dart') || node.isStatic || !_isOfAWidget(node)) {
      return;
    }
    for (final variable in node.fields.variables) {
      final element = variable.declaredFragment?.element;
      final name = variable.name.lexeme;
      if (element == null ||
          _event.hasMatch(name) ||
          !_isCallback(element.type)) {
        continue;
      }
      rule.reportAtToken(
        variable.name,
        arguments: <Object>[name, _expected(name)],
      );
    }
  }

  /// Whether [node] is a field of a widget, or of a mixin that only a
  /// widget can take, such as `mixin Removable on StatelessWidget`.
  static bool _isOfAWidget(FieldDeclaration node) {
    final owner = node.parent?.parent;
    final element = switch (owner) {
      ClassDeclaration() => owner.declaredFragment?.element,
      MixinDeclaration() => owner.declaredFragment?.element,
      _ => null,
    };
    return element != null &&
        element.allSupertypes.any(
          (type) => FlutterElement.isFlutterClass(
            element: type.element,
            name: 'Widget',
          ),
        );
  }

  static bool _isCallback(DartType type) {
    if (type is! FunctionType) return false;
    final result = type.returnType;
    if (result is VoidType) return true;
    return result is InterfaceType &&
        (result.isDartAsyncFuture || result.isDartAsyncFutureOr) &&
        result.typeArguments.length == 1 &&
        result.typeArguments.single is VoidType;
  }

  static String _expected(String name) {
    final isPrivate = name.startsWith('_');
    final bare = isPrivate ? name.substring(1) : name;
    final event = bare.isEmpty
        ? 'onEvent'
        : 'on${bare[0].toUpperCase()}${bare.substring(1)}';
    return isPrivate ? '_$event' : event;
  }
}
