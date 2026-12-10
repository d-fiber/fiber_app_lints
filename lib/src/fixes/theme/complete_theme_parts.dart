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
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/rules/theme/theme_parts_complete.dart';

/// The quick fix of `theme_parts_complete`: writes each part `Theme` misses
/// as a `static const`, rewrites a part held with another type or without
/// `const`, and writes the `super(...)` that gives every part to its own
/// parameter, as `fiber create` writes them.
///
/// ```dart
/// static const Colors colors = Colors();     // added after the last part
///   : super(colors: colors, spacing: radii)  // every part, each to its own name
/// ```
///
/// A constructor that already has another initializer, such as an
/// `assert`, keeps its `super(...)` to the author.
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
    final missing = <String>[];
    final rewritten = <SourceRange, String>{};
    for (final part in ThemePart.held) {
      final variable = ThemePartsComplete.staticOf(declaration: declaration, part: part);
      final field = variable?.parent?.parent;
      if (variable == null) {
        missing.add(_staticOf(part));
      } else if (field is FieldDeclaration &&
          field.fields.variables.length == 1 &&
          !_isRight(field: field, part: part)) {
        rewritten[SourceRange(field.offset, field.length)] = _staticOf(part);
      }
    }
    final statics = body.members.whereType<FieldDeclaration>().where((field) => field.isStatic).toList();
    final invocation = ThemePartsComplete.superOf(declaration);
    final constructor = body.members.whereType<ConstructorDeclaration>().firstOrNull;
    await builder.addDartFileEdit(file, (builder) {
      if (missing.isNotEmpty) {
        final lines = <String>[for (final line in missing) '  $line'].join('\n');
        if (statics.isEmpty) {
          builder.addSimpleInsertion(body.leftBracket.end, '\n$lines\n');
        } else {
          builder.addSimpleInsertion(statics.last.end, '\n$lines');
        }
      }
      for (final MapEntry(key: range, value: code) in rewritten.entries) {
        builder.addSimpleReplacement(range, code);
      }
      if (invocation != null) {
        final column = _columnOf(invocation.superKeyword.offset);
        final arguments = invocation.argumentList;
        builder.addSimpleReplacement(SourceRange(arguments.offset, arguments.length), _argumentsAt(column));
      } else if (constructor != null && constructor.initializers.isEmpty && constructor.body is EmptyFunctionBody) {
        final column = _columnOf(constructor.firstTokenAfterCommentAndMetadata.offset) + 4;
        builder.addSimpleInsertion(constructor.parameters.end, '\n${' ' * (column - 2)}: super${_argumentsAt(column)}');
      }
    });
  }

  /// The column of [offset] in the file.
  int _columnOf(int offset) => offset - (unitResult.content.lastIndexOf('\n', offset - 1) + 1);

  /// The arguments of `super`, written at [column], as `dart format`
  /// writes them.
  static String _argumentsAt(int column) {
    final indent = ' ' * (column + 2);
    return '(\n${[for (final part in ThemePart.held) '$indent${part.name}: ${part.name},\n'].join()}${' ' * column})';
  }

  /// The `static const` that holds [part].
  static String _staticOf(ThemePart part) => 'static const ${part.className} ${part.name} = ${part.className}();';

  /// Whether [field] holds [part] as a `static const` of its type.
  static bool _isRight({required FieldDeclaration field, required ThemePart part}) {
    final type = field.fields.type;
    return field.fields.isConst && type is NamedType && type.name.lexeme == part.className;
  }
}
