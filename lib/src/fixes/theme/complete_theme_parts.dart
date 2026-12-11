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
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_dart.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_parts_complete.dart';

/// The quick fix of `theme_parts_complete`: writes each part `Theme` misses
/// as a `static const`, in its place among the others, writes again a part
/// held with another type, without `const` or not created as `<Part>()`,
/// and gives each part to its own parameter of `super(...)`, as `fiber
/// create` writes them.
///
/// ```dart
/// static const Colors colors = Colors();     // added before the other parts
///   : super(colors: colors, spacing: radii)  // spacing: spacing, the missing parts added in their places
/// ```
///
/// Only what is wrong changes: the other arguments of `super(...)`, the
/// comments and the parts already right stay as they are. A part the fix
/// cannot write without breaking the class is left to the author: one
/// declared with another variable on the same line, or one whose name a
/// getter or a field of `Theme` already takes. When nothing is left that
/// it can change, the fix is not offered, so `fiber fix` never loops on it.
final class CompleteThemeParts extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.completeThemeParts',
    DartFixKindPriority.standard,
    'Complete the parts of Theme',
  );

  /// The fix for the diagnostic of [context].
  CompleteThemeParts({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final declaration = node.thisOrAncestorOfType<ClassDeclaration>();
    final body = declaration?.body;
    if (declaration == null || body is! BlockClassBody) return;
    final edits = <_Edit>[..._staticEdits(declaration: declaration, body: body), ..._superEdits(declaration)];
    if (edits.isEmpty) return;
    await builder.addDartFileEdit(file, (builder) {
      for (final edit in edits) {
        edit.applyTo(builder);
      }
    });
  }

  /// The edits that add or write again the `static const` of each part.
  List<_Edit> _staticEdits({required ClassDeclaration declaration, required BlockClassBody body}) {
    final edits = <_Edit>[];
    final pending = <ThemePart>[];
    int? anchor;
    for (final part in ThemePart.held) {
      final variable = ThemePartsComplete.staticOf(declaration: declaration, part: part);
      final field = variable?.parent?.parent;
      if (variable == null) {
        if (!_isNameTaken(declaration: declaration, name: part.name)) pending.add(part);
        continue;
      }
      if (field is! FieldDeclaration) continue;
      if (pending.isNotEmpty) {
        edits.add(_Edit.insert(offset: _lineStartOf(field.offset), text: _linesOf(pending, isAfter: false)));
        pending.clear();
      }
      anchor = field.end;
      if (field.fields.variables.length != 1 || ThemePartsComplete.isRightStatic(variable: variable, part: part)) {
        continue;
      }
      final start = field.firstTokenAfterCommentAndMetadata.offset;
      edits.add(_Edit.replace(range: SourceRange(start, field.end - start), text: _staticOf(part)));
    }
    if (pending.isNotEmpty) {
      final last = anchor;
      edits.add(
        last == null
            ? _Edit.insert(offset: body.leftBracket.end, text: '\n${_linesOf(pending, isAfter: false)}')
            : _Edit.insert(offset: last, text: _linesOf(pending, isAfter: true)),
      );
    }
    return edits;
  }

  /// The edits that add or correct the arguments of `super(...)`, or add
  /// the whole call to a constructor without initializers.
  List<_Edit> _superEdits(ClassDeclaration declaration) {
    final invocation = ThemePartsComplete.superOf(declaration);
    if (invocation == null) {
      final constructor = declaration.body.members.whereType<ConstructorDeclaration>().firstOrNull;
      if (constructor == null || constructor.initializers.isNotEmpty || constructor.factoryKeyword != null) {
        return const <_Edit>[];
      }
      final column = _columnOf(constructor.firstTokenAfterCommentAndMetadata.offset) + 4;
      return <_Edit>[
        _Edit.insert(
          offset: constructor.parameters.end,
          text: '\n${' ' * (column - 2)}: super${_argumentsAt(column: column, parts: _givable(declaration))}',
        ),
      ];
    }
    final edits = <_Edit>[];
    final missing = <ThemePart>[];
    for (final part in ThemePart.held) {
      final held = ThemePartsComplete.staticOf(declaration: declaration, part: part);
      if (held == null && _isNameTaken(declaration: declaration, name: part.name)) continue;
      final argument = ThemePartsComplete.argumentOf(invocation: invocation, name: part.name);
      if (argument == null) {
        missing.add(part);
        continue;
      }
      final value = argument.argumentExpression;
      if (!ThemePartsComplete.isRightArgument(value: value, part: part, held: held)) {
        edits.add(_Edit.replace(range: SourceRange(value.offset, value.length), text: part.name));
      }
    }
    if (missing.isEmpty) return edits;
    final arguments = invocation.argumentList;
    final last = arguments.arguments.lastOrNull;
    if (last == null) {
      final column = _columnOf(invocation.superKeyword.offset);
      edits.add(
        _Edit.replace(
          range: SourceRange(arguments.offset, arguments.length),
          text: _argumentsAt(column: column, parts: missing),
        ),
      );
      return edits;
    }
    final atEnd = <ThemePart>[];
    for (final part in missing) {
      final next = _nextGiven(invocation: invocation, part: part);
      if (next == null) {
        atEnd.add(part);
        continue;
      }
      final start = next.beginToken.precedingComments?.offset ?? next.offset;
      edits.add(_Edit.insert(offset: start, text: '${part.name}: ${part.name},\n${' ' * _columnOf(start)}'));
    }
    if (atEnd.isEmpty) return edits;
    final indent = ' ' * _columnOf(last.offset);
    final comma = last.endToken.next;
    final isCommaPresent = comma != null && comma.lexeme == ',';
    final added = <String>[for (final part in atEnd) '${part.name}: ${part.name},'].join('\n$indent');
    edits.add(
      isCommaPresent
          ? _Edit.insert(offset: comma.end, text: '\n$indent$added')
          : _Edit.insert(offset: last.end, text: ',\n$indent$added'),
    );
    return edits;
  }

  /// The argument of [invocation] that gives the first part after [part],
  /// in the order `FiberTheme` takes them, before which [part] is written,
  /// or `null` when none follows it.
  static NamedArgument? _nextGiven({required SuperConstructorInvocation invocation, required ThemePart part}) {
    final held = ThemePart.held;
    for (var index = held.indexOf(part) + 1; index < held.length; index++) {
      final argument = ThemePartsComplete.argumentOf(invocation: invocation, name: held[index].name);
      if (argument != null) return argument;
    }
    return null;
  }

  /// The parts [declaration] can give to `super(...)`: all but those whose
  /// `static` is missing and whose name a member already takes.
  static List<ThemePart> _givable(ClassDeclaration declaration) => <ThemePart>[
    for (final part in ThemePart.held)
      if (ThemePartsComplete.staticOf(declaration: declaration, part: part) != null ||
          !_isNameTaken(declaration: declaration, name: part.name))
        part,
  ];

  /// Whether a member of [declaration] other than a `static` already takes
  /// [name], such as a getter `colors`.
  static bool _isNameTaken({required ClassDeclaration declaration, required String name}) =>
      declaration.body.members.any(
        (member) => switch (member) {
          MethodDeclaration(name: final taken) => taken.lexeme == name,
          FieldDeclaration(:final fields) => fields.variables.any((variable) => variable.name.lexeme == name),
          _ => false,
        },
      );

  /// The column of [offset] in the file.
  int _columnOf(int offset) => offset - _lineStartOf(offset);

  /// The start of the line of [offset] in the file.
  int _lineStartOf(int offset) => unitResult.content.lastIndexOf('\n', offset - 1) + 1;

  /// The arguments of `super` for [parts], written at [column], as `dart
  /// format` writes them.
  static String _argumentsAt({required int column, required List<ThemePart> parts}) {
    final indent = ' ' * (column + 2);
    return '(\n${[for (final part in parts) '$indent${part.name}: ${part.name},\n'].join()}${' ' * column})';
  }

  /// The `static const` of [parts], one per line, written to stand after
  /// a member when [isAfter], before one otherwise.
  static String _linesOf(List<ThemePart> parts, {required bool isAfter}) {
    final lines = <String>[for (final part in parts) '  ${_staticOf(part)}'];
    return isAfter ? '\n${lines.join('\n')}' : '${lines.join('\n')}\n';
  }

  /// The `static const` that holds [part].
  static String _staticOf(ThemePart part) => 'static const ${part.className} ${part.name} = ${part.className}();';
}

/// One change of the file: text inserted at an offset, or a range written
/// again.
final class _Edit {
  final SourceRange range;
  final String text;

  const _Edit.replace({required this.range, required this.text});

  _Edit.insert({required int offset, required this.text}) : range = SourceRange(offset, 0);

  void applyTo(DartFileEditBuilder builder) {
    if (range.length == 0) {
      builder.addSimpleInsertion(range.offset, text);
    } else {
      builder.addSimpleReplacement(range, text);
    }
  }
}
