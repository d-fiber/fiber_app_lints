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

import 'package:analyzer/dart/ast/token.dart';
import 'package:fiber_app_lints/src/strings/usage/string_usage.dart';

/// Where one chain `S.<group>.<id>` stands in a Dart source, so a tool can
/// point at it or rename it.
///
/// ```dart
/// // final a = S.tasks.settings;
/// // offset and length cover S.tasks.settings, group is the token tasks,
/// // id the token settings.
/// ```
final class StringChain {
  /// What the chain reads: one string, or a whole group.
  final StringUsage usage;

  /// The offset of the chain in the source, its import prefix included.
  final int offset;

  /// The length of the chain in the source.
  final int length;

  /// The token of the group, `tasks` in `S.tasks.settings`.
  final Token group;

  /// The token of the id, `settings` in `S.tasks.settings`, or `null` when
  /// the chain reads the whole group.
  final Token? id;

  /// The chain read by [usage], at [offset] for [length] code units.
  const StringChain({
    required this.usage,
    required this.offset,
    required this.length,
    required this.group,
    required this.id,
  });
}
