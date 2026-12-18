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

/// The type of a variable of a text, named by the prefix written before
/// `_` in `{i_count}`.
///
/// | Prefix | Dart type      |
/// | ------ | -------------- |
/// | `s`    | `String`       |
/// | `i`    | `int`          |
/// | `d`    | `double`       |
/// | `ls`   | `List<String>` |
/// | `li`   | `List<int>`    |
/// | `ld`   | `List<double>` |
///
/// A list is shown with its values separated by a comma and a space:
/// `{li_counts} tasks` with `[5, 4, 3]` shows `5, 4, 3 tasks`.
enum VariableType {
  /// `{s_name}`: a `String`, shown as it is.
  text(prefix: 's', dartType: 'String', isList: false),

  /// `{i_count}`: an `int`, shown with its `toString()`.
  integer(prefix: 'i', dartType: 'int', isList: false),

  /// `{d_price}`: a `double`, shown with its `toString()` (`2.5`).
  decimal(prefix: 'd', dartType: 'double', isList: false),

  /// `{ls_names}`: a `List<String>`, shown as `Ana, Bo`.
  texts(prefix: 'ls', dartType: 'List<String>', isList: true),

  /// `{li_counts}`: a `List<int>`, shown as `5, 4, 3`.
  integers(prefix: 'li', dartType: 'List<int>', isList: true),

  /// `{ld_prices}`: a `List<double>`, shown as `2.5, 3.0`.
  decimals(prefix: 'ld', dartType: 'List<double>', isList: true);

  /// What the CSV file writes before `_`: `i` in `{i_count}`.
  final String prefix;

  /// The type of the parameter in the generated code: `int`.
  final String dartType;

  /// Whether the value is a list, shown with its values joined by `, `.
  final bool isList;

  const VariableType({required this.prefix, required this.dartType, required this.isList});

  /// The type written [prefix], or `null` when no type has it.
  static VariableType? ofPrefix(String prefix) => values.where((type) => type.prefix == prefix).firstOrNull;

  /// Every prefix with its type, as an error lists them: `s (String), i
  /// (int), ...`.
  static String get choices => values.map((type) => '${type.prefix} (${type.dartType})').join(', ');
}
