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

import 'package:fiber_app_lints/src/strings/table/keys/group_name.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_id.dart';
import 'package:fiber_parity/fiber_parity.dart';
import 'package:meta/meta.dart';

/// Where a string is in the table: its group and its id, both as the
/// generated code names them (`common.next` for `S.common.next`).
///
/// Two keys are equal when both their group and their id are, so a key
/// finds a string in a map or a set.
@immutable
final class StringKey with Parity {
  /// The group, in lowerCamelCase (`signUp`).
  final GroupName group;

  /// The id in its group, in lowerCamelCase (`emailHint`).
  final StringId id;

  /// The key of the string [id] of [group].
  const StringKey({required this.group, required this.id});

  /// How the code reaches the string: `S.common.next`.
  String get chain => 'S.$group.$id';

  @override
  void props(ParityProps props) => props
    ..value(name: 'group', value: group)
    ..value(name: 'id', value: id);

  @override
  String toString() => '$group.$id';
}
