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

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:fiber_app_lints/src/strings/sharing/source_replacement.dart';
import 'package:fiber_app_lints/src/strings/table/keys/group_name.dart';
import 'package:fiber_app_lints/src/strings/table/keys/string_key.dart';
import 'package:fiber_app_lints/src/strings/usage/string_chain.dart';
import 'package:fiber_app_lints/src/strings/usage/string_chain_visitor.dart';
import 'package:fiber_app_lints/src/strings/usage/string_usage.dart';

/// The chains `S.<group>.<id>` of one Dart source, with their place, so a
/// string moved to another key is renamed where the code reads it.
///
/// ```dart
/// final chains = StringChains.of('final a = S.tasks.settings;');
/// final renamed = chains.renamed({tasksSettings: commonSettings});
/// // final a = S.common.settings;
/// ```
final class StringChains {
  /// The source the chains are read from.
  final String source;

  /// Every chain of [source], in the order of the source.
  final List<StringChain> chains;

  /// Whether [source] keeps `S.languageOf(...)` whole, as `final french =
  /// S.languageOf(Language.fr);`: no string can move without breaking the
  /// code that reads it there.
  final bool readsEveryGroup;

  const StringChains._({
    required this.source,
    required this.chains,
    required this.readsEveryGroup,
  });

  /// The chains of [source], read without resolving it: a file with
  /// mistakes gives the chains it can.
  factory StringChains.of(String source) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    final chains = <StringChain>[];
    var readsEveryGroup = false;
    unit.accept(
      StringChainVisitor(
        importPrefixes: <String>{
          for (final directive in unit.directives)
            if (directive case ImportDirective(:final prefix?)) prefix.name,
        },
        onUsage: (usage) =>
            readsEveryGroup = readsEveryGroup || usage is EveryStringUsage,
        onChain: chains.add,
      ),
    );
    return StringChains._(
      source: source,
      chains: chains,
      readsEveryGroup: readsEveryGroup,
    );
  }

  /// The groups [source] reads whole, as `final texts = S.tasks;`: a string
  /// of those cannot move without breaking the code that reads it there.
  Set<GroupName> get wholeGroups => <GroupName>{
    for (final chain in chains)
      if (chain.usage case WholeGroupUsage(:final group)) group,
  };

  /// The chains of [source] that read one of [keys].
  List<StringChain> reading(Set<StringKey> keys) => <StringChain>[
    for (final chain in chains)
      if (chain.usage case SingleStringUsage(:final key)
          when keys.contains(key))
        chain,
  ];

  /// The replacements that make each chain of [renames] read its new key.
  List<SourceReplacement> replacementsFor(Map<StringKey, StringKey> renames) =>
      <SourceReplacement>[
        for (final chain in chains)
          if (chain case StringChain(
            usage: SingleStringUsage(:final key),
            :final group,
            id: final id?,
          ))
            if (renames[key] case final target?) ...<SourceReplacement>[
              SourceReplacement(
                offset: group.offset,
                length: group.length,
                replacement: target.group,
              ),
              SourceReplacement(
                offset: id.offset,
                length: id.length,
                replacement: target.id,
              ),
            ],
      ];

  /// [source] with each chain of [renames] reading its new key.
  String renamed(Map<StringKey, StringKey> renames) =>
      SourceReplacement.applied(
        text: source,
        replacements: replacementsFor(renames),
      );
}
