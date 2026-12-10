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
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/code/code_names.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_reads.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_values.dart';

/// A warning on a value the app adds to the theme that no file of `lib/`
/// reads. Opt-in.
///
/// `fiber create` writes the whole theme, every color, style, space,
/// radius and duration of the standard theme, so the app starts with all
/// of them at hand. Once the design settles, a value no screen reads is
/// kept up to date for nothing, and the next reader wonders where it
/// shows:
///
/// ```dart
/// double get huge => 40;              // read nowhere: remove it
/// FeedbackColors get feedback => ...; // none of its colors is read
/// ```
///
/// A value is read as `Theme.spacing.huge`, as a chain that stops at its
/// part or its group (`final spacing = Theme.spacing;` reads every space),
/// or by another value of the theme, such as `primary.withAlpha(125)`. A
/// style of the fonts is read by its generated `Text.title1(...)`,
/// `RichText.title1(...)` or `LinkText.title1(...)`, and a space by its
/// `Gap.small()` or `Separator.small()`. A group of colors none of whose
/// colors is read is reported once, on its getter in `Colors`. The values
/// Fiber asks for (`@override`) are always read. A name in a comment, in a
/// string or in a test is not a read.
///
/// The rule is opt-in: a new project reads few of its values, and would
/// be flooded. Turn it on once the theme of the app is its own. The quick
/// fix removes the value, or the group with its getter.
final class UnusedThemeValue extends AnalysisRule {
  /// The diagnostic: `{0}` is the value, as a screen reads it.
  static const LintCode code = LintCode(
    'unused_theme_value',
    '{0} is read by no file of lib/.',
    correctionMessage: 'Remove it, or read it in a screen.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The generated widgets that read a value of a part, by part.
  static const Map<ThemePart, List<String>> generatedWidgets = <ThemePart, List<String>>{
    ThemePart.fonts: <String>['Text', 'RichText', 'LinkText'],
    ThemePart.spacing: <String>['Gap', 'Separator'],
  };

  /// The rule, as the plugin registers it.
  UnusedThemeValue() : super(name: 'unused_theme_value', description: 'Each value the app adds to the theme is read.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    registry.addCompilationUnit(
      this,
      ThemeUnitVisitor(
        context: context,
        visitorFor: (part) => part == ThemePart.theme ? null : _Visitor(rule: this, part: part, context: context),
      ),
    );
  }
}

/// Reports the values that break [UnusedThemeValue].
final class _Visitor extends SimpleAstVisitor<void> {
  final UnusedThemeValue rule;
  final ThemePart part;
  final RuleContext context;

  _Visitor({required this.rule, required this.part, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    final main = part.classIn(node);
    if (file == null || main == null) return;
    final reads = ThemeReads.of(
      lib: CodeNames.libOf(file.parent),
      current: file,
      code: context.currentUnit?.content ?? '',
    );
    if (reads.readsWhole(owner: 'Theme', name: part.name)) return;
    final own = _OwnReads()..visitAll(node);
    final groups = <String, ClassDeclaration>{
      for (final declaration in node.declarations.whereType<ClassDeclaration>())
        if (ThemePart.extendedBy(declaration) == null) declaration.namePart.typeName.lexeme: declaration,
    };
    for (final getter in ThemeValues.gettersOf(main)) {
      final name = getter.name.lexeme;
      final group = part == ThemePart.colors ? groups[_typeNameOf(getter)] : null;
      if (group != null) {
        _checkGroup(getter: getter, group: group, reads: reads, own: own);
        continue;
      }
      if (ThemeValues.isOverride(getter) || own.reads(getter) || _isRead(name: name, reads: reads)) continue;
      rule.reportAtToken(getter.name, arguments: <Object>['Theme.${part.name}.$name']);
    }
  }

  /// Reports [getter] of `Colors` when none of the colors of [group] is
  /// read, or each color of [group] that is not.
  void _checkGroup({
    required MethodDeclaration getter,
    required ClassDeclaration group,
    required ThemeReads reads,
    required _OwnReads own,
  }) {
    final name = getter.name.lexeme;
    if (reads.readsWhole(owner: 'colors', name: name)) return;
    final values = ThemeValues.gettersOf(group);
    final unread = <MethodDeclaration>[
      for (final value in values)
        if (!ThemeValues.isOverride(value) && !own.reads(value) && !reads.reads(owner: name, name: value.name.lexeme))
          value,
    ];
    final isRequired = ThemeValues.isOverride(getter) || values.any(ThemeValues.isOverride);
    if (unread.length == values.length && !isRequired) {
      rule.reportAtToken(getter.name, arguments: <Object>['Theme.colors.$name']);
      return;
    }
    for (final value in unread) {
      rule.reportAtToken(value.name, arguments: <Object>['Theme.colors.$name.${value.name.lexeme}']);
    }
  }

  /// Whether [name], a value of [part], is read through `Theme` or through
  /// a generated widget.
  bool _isRead({required String name, required ThemeReads reads}) =>
      reads.reads(owner: part.name, name: name) ||
      (UnusedThemeValue.generatedWidgets[part] ?? const <String>[]).any(
        (widget) => reads.reads(owner: widget, name: name),
      );

  static String? _typeNameOf(MethodDeclaration getter) => switch (getter.declaredFragment?.element.returnType) {
    final InterfaceType type => type.element.name,
    _ => null,
  };
}

/// The values of the theme a file reads by their own name, such as the
/// `primary` of `Color get highlight => primary.withAlpha(125);`.
final class _OwnReads extends RecursiveAstVisitor<void> {
  final List<Element> _read = <Element>[];

  void visitAll(CompilationUnit unit) => unit.accept(this);

  /// Whether [getter] is read by its name in the file.
  bool reads(MethodDeclaration getter) {
    final element = getter.declaredFragment?.element;
    return element != null && _read.contains(element);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    if (element is GetterElement) _read.add(element.baseElement);
    super.visitSimpleIdentifier(node);
  }
}
