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
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';

/// A warning on a dialog, a snackbar or a navigation started in the
/// `initState` of a provider.
///
/// `initState` runs during the first build of the screen, and Flutter
/// cannot open a dialog or another screen in the middle of a build. The
/// provider has `ready(BuildContext context)` for them, which runs once the
/// screen is drawn. A closure of `initState`, such as a listener, runs
/// later and is left alone.
///
/// Bad, then good:
///
/// ```dart
/// @override
/// void initState(BuildContext context) {
///   if (state.isFirstLaunch) {
///     unawaited(showDialog(context: context, builder: Onboarding.new));
///   }
/// }
///
/// @override
/// void ready(BuildContext context) {
///   if (state.isFirstLaunch) {
///     unawaited(showDialog(context: context, builder: Onboarding.new));
///   }
/// }
/// ```
final class NavigationInInitState extends AnalysisRule {
  /// The diagnostic.
  static const LintCode code = LintCode(
    'navigation_in_init_state',
    'initState opens a screen or a dialog during the first build.',
    correctionMessage:
        'Move it to ready(BuildContext context), which runs once the screen '
        'is drawn.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The functions of Flutter that show a dialog, a sheet, a menu or a
  /// page above the screen.
  static const Set<String> shows = <String>{
    'showDialog',
    'showModalBottomSheet',
    'showGeneralDialog',
    'showCupertinoDialog',
    'showCupertinoModalPopup',
    'showDatePicker',
    'showDateRangePicker',
    'showTimePicker',
    'showMenu',
    'showSearch',
    'showAboutDialog',
    'showLicensePage',
    'showBottomSheet',
    'showAdaptiveDialog',
  };

  /// The rule, as the plugin registers it.
  NavigationInInitState()
    : super(
        name: 'navigation_in_init_state',
        description:
            'A provider opens dialogs and screens in ready, not in '
            'initState.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addMethodDeclaration(this, _Visitor(rule: this, context: context));
  }
}

/// Finds the `initState` of the providers and of the mixins they use.
final class _Visitor extends SimpleAstVisitor<void> {
  final NavigationInInitState rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if ((context.currentUnit?.file.path ?? '').endsWith('.g.dart') ||
        node.name.lexeme != 'initState' ||
        node.isStatic) {
      return;
    }
    final owner = node.parent?.parent;
    final members = switch (owner) {
      ClassDeclaration() when _isProvider(owner.declaredFragment?.element) =>
        owner.body.members,
      MixinDeclaration()
          when _isProviderMixin(owner.declaredFragment?.element) =>
        owner.body.members,
      _ => null,
    };
    if (members == null) return;
    final finder = _Finder(
      methods: <String, MethodDeclaration>{
        for (final member in members)
          if (member is MethodDeclaration &&
              !member.isStatic &&
              !member.isGetter &&
              !member.isSetter)
            member.name.lexeme: member,
      },
      visiting: <String>{'initState'},
    );
    node.body.accept(finder);
    final end = _firstFrameEnd(node.body);
    for (final found in finder.found) {
      if (found.offset < end) {
        rule.reportAtNode(found);
      }
    }
  }

  static bool _isProvider(Element? element) =>
      element != null && ProviderFile.isProvider(element);

  static bool _isProviderMixin(MixinElement? element) =>
      element != null &&
      element.superclassConstraints.any(
        (type) =>
            ProviderFile.isProvider(type.element) ||
            (type.element.name == 'ProviderNotifier' &&
                ProviderFile.isFramework(type.element)),
      );

  /// Where the first frame ends in [body]: after the first statement of an
  /// `async` body that waits, the rest runs once the screen is drawn.
  static int _firstFrameEnd(FunctionBody body) {
    if (body is! BlockFunctionBody || !body.isAsynchronous) return body.end;
    for (final statement in body.block.statements) {
      if ((statement is ExpressionStatement ||
              statement is VariableDeclarationStatement) &&
          _Awaits.isIn(statement)) {
        return statement.end;
      }
    }
    return body.end;
  }
}

/// Whether a statement waits, outside of its closures.
final class _Awaits extends RecursiveAstVisitor<void> {
  bool found = false;

  _Awaits._();

  static bool isIn(AstNode node) {
    final awaits = _Awaits._();
    node.accept(awaits);
    return awaits.found;
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitAwaitExpression(AwaitExpression node) {
    found = true;
  }
}

/// The dialogs and navigations of a body, outside its closures, each
/// reported once as the whole call that starts it. A call to a method of
/// the same provider that opens one, such as `_openOnboarding(context)`,
/// is one too.
final class _Finder extends RecursiveAstVisitor<void> {
  final List<Expression> found = <Expression>[];

  /// The methods of the provider, by name.
  final Map<String, MethodDeclaration> methods;

  /// The methods being read, so that a recursion ends.
  final Set<String> visiting;

  _Finder({required this.methods, required this.visiting});

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.target;
    final helper = methods[node.methodName.name];
    if ((target == null || target is ThisExpression) &&
        helper != null &&
        node.methodName.element is MethodElement &&
        !visiting.contains(node.methodName.name)) {
      final inner = _Finder(
        methods: methods,
        visiting: <String>{...visiting, node.methodName.name},
      );
      helper.body.accept(inner);
      if (inner.found.isNotEmpty) {
        _add(node);
        return;
      }
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (_navigates(node)) {
      _add(_callOf(node));
    }
  }

  void _add(Expression call) {
    if (!found.any((other) => identical(other, call))) {
      found.add(call);
    }
  }

  /// Whether [node] names a `show` function of Flutter, a member of
  /// `ScaffoldMessenger` that shows, `Navigator` or one of its members, or
  /// the generated `navigator`.
  static bool _navigates(SimpleIdentifier node) {
    final element = node.element;
    if (element == null) return false;
    if (element is TopLevelFunctionElement) {
      return NavigationInInitState.shows.contains(element.name) &&
          FlutterElement.isFlutter(element);
    }
    if (node.name == 'navigator') {
      return element.library?.uri.path.endsWith('/gen/app_routes.g.dart') ??
          false;
    }
    if (_isNavigator(element)) return true;
    final owner = element.enclosingElement;
    if (owner == null) return false;
    return _isNavigator(owner) ||
        (FlutterElement.isFlutterClass(
              element: owner,
              name: 'ScaffoldMessengerState',
            ) &&
            (element.name == 'showSnackBar' ||
                element.name == 'showMaterialBanner'));
  }

  static bool _isNavigator(Element element) =>
      FlutterElement.isFlutterClass(element: element, name: 'Navigator') ||
      FlutterElement.isFlutterClass(element: element, name: 'NavigatorState');

  /// The whole call [node] is part of: `Navigator.of(context).pop()` for
  /// its `Navigator`, `context.navigator.settings()` for its `navigator`.
  static Expression _callOf(SimpleIdentifier node) {
    Expression current = node;
    while (true) {
      final parent = current.parent;
      final isPart = switch (parent) {
        MethodInvocation() =>
          identical(parent.target, current) ||
              identical(parent.methodName, current),
        PropertyAccess() =>
          identical(parent.target, current) ||
              identical(parent.propertyName, current),
        PrefixedIdentifier() => true,
        FunctionExpressionInvocation() => identical(parent.function, current),
        CascadeExpression() => true,
        _ => false,
      };
      if (!isPart || parent is! Expression) return current;
      current = parent;
    }
  }
}
