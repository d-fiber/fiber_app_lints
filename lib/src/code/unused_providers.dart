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

import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';
import 'package:fiber_app_lints/src/code/app_unit.dart';
import 'package:fiber_app_lints/src/code/unused_code_kind.dart';
import 'package:fiber_app_lints/src/code/unused_declaration.dart';
import 'package:fiber_app_lints/src/code/unused_finder.dart';
import 'package:fiber_app_lints/src/code/use_key.dart';
import 'package:path/path.dart' as p;

/// The providers no view creates.
final class UnusedProviders extends UnusedFinder {
  /// The finder of the files of [app].
  const UnusedProviders(super.app);

  @override
  List<UnusedDeclaration> findIn(AppUnit unit) => <UnusedDeclaration>[
    for (final provider in ProviderFile.providersOf(unit.result.unit))
      if (!app.units.any(
        (other) =>
            other.path != unit.path &&
            (other.isTest || ViewFile.isView(other.path)) &&
            other.names.contains(useKeyOf(provider.declaration.declaredFragment?.element)),
      ))
        UnusedDeclaration(
          kind: UnusedCodeKind.provider,
          path: unit.path,
          line: unit.lineOf(provider.declaration.namePart.typeName.offset),
          name: provider.name,
          detail: 'create it in ${_viewOf(provider: provider.name, path: unit.path)}, or remove it',
        ),
  ];

  /// The file of the view of [provider], declared in the file at [path]:
  /// `http_settings_view.dart` for `http_settings_provider.dart`.
  static String _viewOf({required String provider, required String path}) {
    final base = FeatureFolder.baseOf(p.posix.basename(path));
    if (base != null) return '$base${ViewFile.suffix}';
    return ViewFile.fileNameOf(provider.replaceFirst(RegExp(r'Provider$'), ''));
  }
}
