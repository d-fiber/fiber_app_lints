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

import 'package:fiber_app_lints/src/strings/table/keys/string_id.dart';
import 'package:fiber_app_lints/src/strings/table/variables/string_template.dart';
import 'package:fiber_app_lints/src/strings/table/variables/string_variable.dart';

/// One string of a group: its id and its text in each language.
final class TranslatedString {
  /// The id in its group, in lowerCamelCase (`emailHint`).
  final StringId id;

  /// The text in each language of the table, in the order of its columns,
  /// empty when that language has no translation.
  final List<String> texts;

  /// The string [id] with [texts], one per language of the table.
  const TranslatedString({required this.id, required this.texts});

  /// The text shown in a language without its own translation: the first
  /// text of the row that is not empty, or an empty text when the whole row
  /// is.
  ///
  /// ```dart
  /// const TranslatedString(id: StringId('hello'), texts: ['', 'Bonjour'])
  ///     .fallback; // Bonjour
  /// ```
  String get fallback => texts.firstWhere((text) => text.isNotEmpty, orElse: () => '');

  /// The variables of the string, in the order they first appear in its
  /// [fallback]: the parameters of its method, none for a getter.
  ///
  /// Every language of the string writes the same ones, which the table
  /// checks when it reads the row.
  ///
  /// ```dart
  /// const TranslatedString(id: StringId('title'), texts: ['{i_tasks} New task'])
  ///     .variables; // [{i_tasks}]
  /// ```
  List<StringVariable> get variables => StringTemplate.parse(fallback).variables;
}
