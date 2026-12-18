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

import 'package:fiber_app_lints/src/strings/table/variables/string_template.dart';
import 'package:fiber_app_lints/src/strings/table/variables/string_variable.dart';
import 'package:fiber_app_lints/src/strings/table/variables/text_part.dart';

/// [text] as a Dart string literal in single quotes, which gives back
/// exactly [text]: `It's $5` gives `'It\'s \$5'`.
String dartLiteral(String text) => "'${_escaped(text)}'";

/// [text] as a Dart string literal in single quotes, each variable of the
/// text shown by an interpolation of its parameter, and every other
/// character kept as it is.
///
/// A list shows its values separated by a comma and a space; any other
/// value shows its `toString()`. A text without variables gives the same
/// literal as [dartLiteral].
///
/// ```dart
/// dartTemplateLiteral('{i_tasks} New task'); // '$tasks New task'
/// dartTemplateLiteral('{li_counts} tasks'); // '${counts.join(', ')} tasks'
/// ```
String dartTemplateLiteral(String text) {
  final parts = StringTemplate.parse(text).parts;
  final code = StringBuffer("'");
  for (var index = 0; index < parts.length; index++) {
    switch (parts[index]) {
      case LiteralPart(:final text):
        code.write(_escaped(text));
      case VariablePart(:final variable):
        final next = index + 1 < parts.length ? parts[index + 1] : null;
        code.write(_interpolationOf(variable: variable, next: next));
    }
  }
  code.write("'");
  return code.toString();
}

/// The interpolation that shows [variable], followed by [next]: braces
/// only where the name would otherwise run into the next characters.
String _interpolationOf({required StringVariable variable, required TextPart? next}) {
  final name = variable.name;
  if (variable.type.isList) {
    return "\${$name.join(', ')}";
  }
  final isRunningOn = next is LiteralPart && next.text.startsWith(_identifierCharacter);
  return isRunningOn ? '\${$name}' : '\$$name';
}

/// [text] escaped for a literal in single quotes.
String _escaped(String text) => text
    .replaceAll(r'\', r'\\')
    .replaceAll("'", r"\'")
    .replaceAll(r'$', r'\$')
    .replaceAll('\n', r'\n')
    .replaceAll('\r', r'\r');

/// A character that would continue the name of an interpolation.
final RegExp _identifierCharacter = RegExp('[A-Za-z0-9_]');
