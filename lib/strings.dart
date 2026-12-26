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

/// The texts of an app that both `fiber_app` and the rules share: the CSV
/// file, its table, the generated getters, their usages and the texts
/// written twice. `dart run fiber_app:strings` writes from it, and the
/// strings rules and fixes read from it, so both always agree.
library;

export 'package:fiber_app_lints/src/command/command_exit.dart';
export 'package:fiber_app_lints/src/strings/csv/reading/csv_parsing.dart';
export 'package:fiber_app_lints/src/strings/csv/reading/csv_reader.dart';
export 'package:fiber_app_lints/src/strings/csv/reading/csv_syntax_exception.dart';
export 'package:fiber_app_lints/src/strings/csv/rows/csv_row.dart';
export 'package:fiber_app_lints/src/strings/csv/rows/line_number.dart';
export 'package:fiber_app_lints/src/strings/csv/rows/row_removal.dart';
export 'package:fiber_app_lints/src/strings/generation/file_header_section.dart';
export 'package:fiber_app_lints/src/strings/generation/format_library.dart';
export 'package:fiber_app_lints/src/strings/generation/generated_section.dart';
export 'package:fiber_app_lints/src/strings/generation/groups/group_class_section.dart';
export 'package:fiber_app_lints/src/strings/generation/groups/string_getter.dart';
export 'package:fiber_app_lints/src/strings/generation/groups/strings_in_section.dart';
export 'package:fiber_app_lints/src/strings/generation/literals/dart_literal.dart';
export 'package:fiber_app_lints/src/strings/generation/literals/locale_literal.dart';
export 'package:fiber_app_lints/src/strings/generation/localization/language_enum_section.dart';
export 'package:fiber_app_lints/src/strings/generation/localization/strings_class_section.dart';
export 'package:fiber_app_lints/src/strings/generation/localization/strings_delegate_section.dart';
export 'package:fiber_app_lints/src/strings/generation/strings_file.dart';
export 'package:fiber_app_lints/src/strings/languages/language_tag.dart';
export 'package:fiber_app_lints/src/strings/languages/unsupported_language_tag.dart';
export 'package:fiber_app_lints/src/strings/location/strings_csv_path.dart';
export 'package:fiber_app_lints/src/strings/naming/dart_identifier.dart';
export 'package:fiber_app_lints/src/strings/naming/words.dart';
export 'package:fiber_app_lints/src/strings/sharing/common_strings.dart';
export 'package:fiber_app_lints/src/strings/sharing/repeated_string.dart';
export 'package:fiber_app_lints/src/strings/sharing/source_replacement.dart';
export 'package:fiber_app_lints/src/strings/sharing/string_chains.dart';
export 'package:fiber_app_lints/src/strings/table/keys/group_name.dart';
export 'package:fiber_app_lints/src/strings/table/keys/string_id.dart';
export 'package:fiber_app_lints/src/strings/table/keys/string_key.dart';
export 'package:fiber_app_lints/src/strings/table/reading/key_column.dart';
export 'package:fiber_app_lints/src/strings/table/reading/keys_in_snake_case.dart';
export 'package:fiber_app_lints/src/strings/table/reading/string_row.dart';
export 'package:fiber_app_lints/src/strings/table/reading/string_table_exception.dart';
export 'package:fiber_app_lints/src/strings/table/reading/table_header.dart';
export 'package:fiber_app_lints/src/strings/table/string_group.dart';
export 'package:fiber_app_lints/src/strings/table/string_table.dart';
export 'package:fiber_app_lints/src/strings/table/translated_string.dart';
export 'package:fiber_app_lints/src/strings/table/variables/string_template.dart';
export 'package:fiber_app_lints/src/strings/table/variables/string_variable.dart';
export 'package:fiber_app_lints/src/strings/table/variables/text_part.dart';
export 'package:fiber_app_lints/src/strings/table/variables/variable_mistake.dart';
export 'package:fiber_app_lints/src/strings/table/variables/variable_type.dart';
export 'package:fiber_app_lints/src/strings/usage/string_chain.dart';
export 'package:fiber_app_lints/src/strings/usage/string_chain_visitor.dart';
export 'package:fiber_app_lints/src/strings/usage/string_usage.dart';
export 'package:fiber_app_lints/src/strings/usage/string_usages.dart';
