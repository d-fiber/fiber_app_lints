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
import 'package:fiber_app_lints/src/strings/table/keys/string_key.dart';

/// What one expression of the code that starts at `S` reaches: every
/// string, a whole group, or one string.
sealed class StringUsage {
  const StringUsage();

  /// The usage of [chain], the source of an expression that starts with
  /// `S.`, white space removed (`S.common.next.length`).
  ///
  /// A chain that stops at a group (`S.common`) reaches the whole group, since
  /// the group may be given to code that reads any of its strings. A longer
  /// chain reaches the string its second and third parts name, whatever
  /// follows them, the arguments of a string with variables included
  /// (`S.home.title(3).length` reaches `home.title`).
  factory StringUsage.ofChain(String chain) {
    final parts = chain.split('.');
    final group = GroupName(parts[1]);
    if (parts.length == 2) return WholeGroupUsage(group);
    final id = parts[2];
    final call = id.indexOf('(');
    return SingleStringUsage(StringKey(group: group, id: StringId(call < 0 ? id : id.substring(0, call))));
  }
}

/// `S.languageOf(...)` kept whole (`final french =
/// S.languageOf(Language.fr);`), which may read any string later, so every
/// string counts as used.
final class EveryStringUsage extends StringUsage {
  /// The usage of every string.
  const EveryStringUsage();
}

/// A chain that stops at a group (`S.common`), which counts every string of
/// the group as used.
final class WholeGroupUsage extends StringUsage {
  /// The group the chain stops at. It names no group of the table when the
  /// chain reads another member of `S` (`S.current`).
  final GroupName group;

  /// The usage of [group] as a whole.
  const WholeGroupUsage(this.group);
}

/// A chain that reaches one string (`S.common.next`, `S.common.next.length`).
final class SingleStringUsage extends StringUsage {
  /// The string the chain reaches. It names no string of the table when the
  /// chain reads something else under `S`.
  final StringKey key;

  /// The usage of the string [key].
  const SingleStringUsage(this.key);
}
