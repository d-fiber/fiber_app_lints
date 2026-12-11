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

import 'package:fiber_app_lints/src/code/code_change.dart';
import 'package:fiber_app_lints/src/code/unused_code_kind.dart';

/// A declaration of the app that nothing uses, as `fiber code unused`
/// lists it, with what `fiber code clean` changes for it.
///
/// ```dart
/// declaration.listed;
/// // lib/src/features/tasks/widgets/task_badge.dart:31 TaskBadge: a widget no screen builds
/// ```
final class UnusedDeclaration {
  /// What the declaration is, and why it is listed.
  final UnusedCodeKind kind;

  /// The file that declares it, from the root of the app, as
  /// `lib/src/features/tasks/widgets/task_badge.dart`.
  final String path;

  /// The line of its name, from 1.
  final int line;

  /// Its name, `Provider.member` for a member.
  final String name;

  /// What the listing adds, such as the route of a view, or an empty
  /// text.
  final String detail;

  /// What `fiber code clean` changes to remove it, or none when it is
  /// changed by hand.
  final List<CodeChange> changes;

  /// The declaration [name] of [kind], at [line] of [path].
  const UnusedDeclaration({
    required this.kind,
    required this.path,
    required this.line,
    required this.name,
    this.detail = '',
    this.changes = const <CodeChange>[],
  });

  /// The declaration as the commands list it.
  String get listed => '$path:$line $name: ${kind.reason}${detail.isEmpty ? '' : ' ($detail)'}';
}
