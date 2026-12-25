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
import 'package:fiber_app_lints/src/analysis/provider/declared_member.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/provider/view_reads.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';
import 'package:fiber_app_lints/src/code/app_unit.dart';
import 'package:fiber_app_lints/src/code/unused_code_kind.dart';
import 'package:fiber_app_lints/src/code/unused_declaration.dart';
import 'package:fiber_app_lints/src/code/unused_finder.dart';
import 'package:path/path.dart' as p;

/// The public members of the providers, of their states and of their
/// named extensions, that no view of their folder reads.
final class UnusedProviderMembers extends UnusedFinder {
  /// The finder of the files of [app].
  const UnusedProviderMembers(super.app);

  @override
  List<UnusedDeclaration> findIn(AppUnit unit) {
    final node = unit.result.unit;
    final providers = ProviderFile.providersOf(node);
    if (providers.isEmpty) return const <UnusedDeclaration>[];
    final folder = p.posix.dirname(unit.path);
    final readers = <AppUnit>[
      for (final other in app.units)
        if (other.isTest || (ViewFile.isView(other.path) && p.posix.dirname(other.path) == folder)) other,
    ];
    final unused = <UnusedDeclaration>[];
    for (final provider in providers) {
      final views = ViewReads(<String>{provider.name, provider.stateName});
      for (final reader in readers) {
        parseString(content: reader.result.content, throwIfDiagnostics: false).unit.accept(views);
        views.clearLocals();
      }
      final state = provider.stateIn(node);
      final owners = <String, List<ClassMember>>{
        provider.name: provider.declaration.body.members,
        if (state != null) provider.stateName: state.body.members,
        for (final declaration in node.declarations.whereType<ExtensionDeclaration>())
          if (declaration.name != null && _extends(extension: declaration, provider: provider))
            declaration.name?.lexeme ?? '': declaration.body.members,
      };
      for (final MapEntry(key: owner, value: members) in owners.entries) {
        for (final member in members) {
          for (final declared in DeclaredMember.of(member)) {
            final name = declared.name.lexeme;
            if (name.startsWith('_') || views.names.contains(name)) continue;
            unused.add(
              UnusedDeclaration(
                kind: UnusedCodeKind.providerMember,
                path: unit.path,
                line: unit.lineOf(declared.name.offset),
                name: '$owner.$name',
              ),
            );
          }
        }
      }
    }
    return unused;
  }

  /// Whether [extension] extends the state or the class of [provider].
  static bool _extends({required ExtensionDeclaration extension, required ProviderDeclaration provider}) {
    final extended = extension.declaredFragment?.element.extendedType.element;
    return extended != null &&
        (extended == provider.state.element || extended == provider.declaration.declaredFragment?.element);
  }
}
