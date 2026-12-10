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

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/code/code_names.dart';
import 'package:fiber_app_lints/src/analysis/code/lib_uses.dart';

/// The values of the theme the Dart files of `lib/` read, as the pairs of
/// names they write: `spacing.small`, `feedback.error`, `Text.title1`.
///
/// A screen reads a value through a chain, `Theme.colors.feedback.error`,
/// so a value is read when its owner and its name are written one after
/// the other, comments and strings left out. A chain that stops at a
/// part or a group, as `final colors = Theme.colors.feedback;`, reads it
/// whole.
///
/// The generated widgets read every style of the fonts and every space,
/// and declare a constructor for each, so their reads of `fonts` and
/// `spacing` and their own `Text.title1` or `Gap.small` do not count: a
/// use of the generated constructor in the code of the app, as
/// `Text.title1(...)` or `Gap.small()`, does.
///
/// ```dart
/// final reads = ThemeReads.of(lib: lib, current: file, code: code);
/// reads.reads('spacing', 'small'); // Gap.small() or Theme.spacing.small
/// ```
final class ThemeReads {
  /// The owners of the values the generated widgets read or declare for
  /// every value.
  static const List<String> generatedOwners = <String>[
    'fonts',
    'spacing',
    'Text',
    'RichText',
    'LinkText',
    'Gap',
    'Separator',
  ];

  final List<String> _pairs;
  final List<String> _whole;

  const ThemeReads._({required List<String> pairs, required List<String> whole}) : _pairs = pairs, _whole = whole;

  /// The reads of the Dart files of [lib], [code] standing for the text of
  /// [current], which the editor may not have saved.
  factory ThemeReads.of({required Folder lib, required File current, required String code}) {
    final pairs = <String>[];
    final whole = <String>[];
    final generated = lib.provider.pathContext.join(lib.path, 'gen');
    for (final file in LibUses.dartFilesOf(lib)) {
      final text = file.path == current.path ? code : CodeNames.read(file);
      if (text == null) continue;
      _scan(code: text, isGenerated: file.path.startsWith(generated), pairs: pairs, whole: whole);
    }
    return ThemeReads._(pairs: pairs, whole: whole);
  }

  /// Whether a file reads [name] of [owner], as `owner.name`.
  bool reads({required String owner, required String name}) => _pairs.contains('$owner.$name');

  /// Whether a file reads [name] of [owner] whole, its chain stopping there,
  /// as `final feedback = Theme.colors.feedback;`.
  bool readsWhole({required String owner, required String name}) => _whole.contains('$owner.$name');

  static void _scan({
    required String code,
    required bool isGenerated,
    required List<String> pairs,
    required List<String> whole,
  }) {
    final unit = parseString(content: code, throwIfDiagnostics: false).unit;
    for (var token = unit.beginToken; !token.isEof; token = token.next ?? unit.endToken) {
      final dot = token.next;
      final name = dot?.next;
      if (!token.isIdentifier || dot == null || !_isDot(dot) || name == null || !name.isIdentifier) continue;
      if (isGenerated && generatedOwners.contains(token.lexeme)) continue;
      final pair = '${token.lexeme}.${name.lexeme}';
      pairs.add(pair);
      final after = name.next;
      if (after == null || !_isDot(after)) whole.add(pair);
    }
  }

  static bool _isDot(Token token) => token.type == TokenType.PERIOD || token.type == TokenType.QUESTION_PERIOD;
}
