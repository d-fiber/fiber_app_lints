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

import 'package:fiber_app_lints/src/strings/table/variables/variable_type.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:meta/meta.dart';

/// A value a text receives from the code: `{i_tasks}` in
/// `{i_tasks} New task` is the variable `tasks` of type `int`, a parameter
/// of the generated method.
@immutable
final class StringVariable with Parity {
  /// The name of the parameter, in lowerCamelCase: `firstName` for
  /// `{s_first_name}`.
  final String name;

  /// The type of the parameter.
  final VariableType type;

  /// The variable [name] of [type].
  const StringVariable({required this.name, required this.type});

  /// The parameter in the generated code: `int tasks`.
  String get parameter => '${type.dartType} $name';

  @override
  void props(ParityProps props) => props
    ..value(name: 'name', value: name)
    ..value(name: 'type', value: type);

  @override
  String toString() => '{${type.prefix}_$name}';
}
