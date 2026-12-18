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

import 'package:fiber_app_lints/src/strings/naming/dart_identifier.dart';
import 'package:fiber_app_lints/src/strings/naming/words.dart';
import 'package:fiber_app_lints/src/strings/table/variables/string_variable.dart';
import 'package:fiber_app_lints/src/strings/table/variables/text_part.dart';
import 'package:fiber_app_lints/src/strings/table/variables/variable_mistake.dart';
import 'package:fiber_app_lints/src/strings/table/variables/variable_type.dart';

/// A text of the CSV file read as words and variables.
///
/// A variable is written `{<type>_<name>}`: `{i_tasks} New task` shows the
/// `int` named `tasks`, then ` New task`. The name is written in
/// lowerCamelCase in the code (`{s_first_name}` gives `firstName`). Only
/// braces of that shape are read; any other, such as `{name}`, `{}` or a
/// brace alone, stays in the text as it is.
///
/// ```dart
/// StringTemplate.parse('{i_tasks} New task').variables; // [{i_tasks}]
/// ```
final class StringTemplate {
  /// The words and the variables of the text, in its order.
  final List<TextPart> parts;

  const StringTemplate._(this.parts);

  /// [text] read as words and variables.
  ///
  /// Throws an [UnknownVariableType] for a prefix that names no type, an
  /// [InvalidVariableName] for a name that cannot name a parameter, and a
  /// [VariableWithTwoTypes] for one name written with two types.
  factory StringTemplate.parse(String text) {
    final parts = <TextPart>[];
    final seen = <String, StringVariable>{};
    var start = 0;
    for (final match in _variablePattern.allMatches(text)) {
      final variable = _variableOf(match);
      if (seen[variable.name] case final first? when first.type != variable.type) {
        throw VariableWithTwoTypes(first: first, second: variable);
      }
      seen[variable.name] = variable;
      if (match.start > start) {
        parts.add(LiteralPart(text.substring(start, match.start)));
      }
      parts.add(VariablePart(variable));
      start = match.end;
    }
    if (start < text.length) {
      parts.add(LiteralPart(text.substring(start)));
    }
    return StringTemplate._(List.unmodifiable(parts));
  }

  /// The variables of the text, each once, in the order they first appear.
  List<StringVariable> get variables {
    final names = <String>{};
    return [
      for (final part in parts)
        if (part case VariablePart(:final variable) when names.add(variable.name)) variable,
    ];
  }

  static StringVariable _variableOf(RegExpMatch match) {
    final written = match[0]!;
    final prefix = match[1]!;
    final type = VariableType.ofPrefix(prefix);
    if (type == null) {
      throw UnknownVariableType(written: written, prefix: prefix);
    }
    final name = lowerCamelCase(match[2]!);
    if (name.isEmpty || !isDartIdentifier(name) || _hiddenNames.contains(name)) {
      throw InvalidVariableName(written: written, name: name);
    }
    return StringVariable(name: name, type: type);
  }
}

/// `{<letters>_<identifier>}`: the shape of a variable, its prefix in the
/// first group and its name in the second.
final RegExp _variablePattern = RegExp(r'\{([A-Za-z]+)_([A-Za-z_][A-Za-z0-9_]*)\}');

/// The names a parameter cannot take, beyond the reserved words: the types
/// of the parameters, which the name would hide, and the words Dart reads
/// as keywords in some places.
const Set<String> _hiddenNames = {
  'int',
  'double',
  'abstract',
  'as',
  'async',
  'await',
  'covariant',
  'deferred',
  'dynamic',
  'export',
  'extension',
  'external',
  'factory',
  'get',
  'implements',
  'import',
  'interface',
  'late',
  'library',
  'mixin',
  'operator',
  'part',
  'required',
  'set',
  'static',
  'sync',
  'typedef',
  'yield',
};
