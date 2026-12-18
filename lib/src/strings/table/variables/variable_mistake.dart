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

import 'package:fiber_app_lints/src/strings/table/variables/string_variable.dart';
import 'package:fiber_app_lints/src/strings/table/variables/variable_type.dart';

/// A variable of a text that cannot be generated, found while reading the
/// text. The table turns it into a refusal that names the line, the string
/// and the language.
sealed class VariableMistake implements Exception {
  const VariableMistake();

  /// What is wrong and how to fix it, written after the text it is in.
  String get reason;
}

/// A variable whose prefix names no type: `{b_isOn}`, `{x_count}`.
final class UnknownVariableType extends VariableMistake {
  /// The variable as the text writes it, braces included.
  final String written;

  /// The prefix that names no type.
  final String prefix;

  /// The refusal of [written], whose [prefix] names no type.
  const UnknownVariableType({required this.written, required this.prefix});

  @override
  String get reason =>
      'writes the variable $written, but "$prefix" is not a type: write one of ${VariableType.choices} '
      'before the _';
}

/// A variable whose name cannot name a parameter: a reserved word
/// (`{s_class}`) or a type it would hide (`{i_int}`).
final class InvalidVariableName extends VariableMistake {
  /// The variable as the text writes it, braces included.
  final String written;

  /// The name the parameter would have.
  final String name;

  /// The refusal of [written], whose parameter would be [name].
  const InvalidVariableName({required this.written, required this.name});

  @override
  String get reason => 'writes the variable $written, but "$name" cannot name a parameter: rename it';
}

/// One name written with two types in the same text: `{i_count}` and
/// `{s_count}`.
final class VariableWithTwoTypes extends VariableMistake {
  /// The variable as the text first writes it.
  final StringVariable first;

  /// The same name with another type, later in the text.
  final StringVariable second;

  /// The refusal of [second], whose name [first] already has with another
  /// type.
  const VariableWithTwoTypes({required this.first, required this.second});

  @override
  String get reason => 'writes the variable ${first.name} as $first and as $second: a variable has one type';
}
