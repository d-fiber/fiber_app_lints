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

import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:fiber_app_lints/src/analysis/project/app_only_rule.dart';
import 'package:fiber_app_lints/src/app_lints.dart';
import 'package:fiber_app_lints/src/fixes/select/add_select.dart';
import 'package:fiber_lint_foundation/lint_foundation.dart';

/// The plugin the analysis server loads when `analysis_options.yaml` enables
/// `app_lints`.
final plugin = AppPlugin();

/// The `app_lints` analyzer plugin: the rules about provider, those shared
/// by both sides of a Fiber project, and those of its app side, its
/// screens, providers, routes, texts and assets.
///
/// A project gets it with `include: package:fiber_app/lints.yaml`, with no
/// `plugins:` block of its own. The rules about provider run wherever the
/// plugin does; the others only in a package that depends on `fiber_app`.
/// The opt-in rules are turned on under `diagnostics:`:
///
/// ```yaml
/// plugins:
///   fiber_app_lints:
///     diagnostics:
///       unguarded_notify: true
/// ```
final class AppPlugin extends Plugin {
  @override
  String get name => 'fiber_app_lints';

  @override
  void register(PluginRegistry registry) {
    registry
      ..registerLints(<Lint>[
        ...providerLints,
        ...AppOnlyRule.all(<Lint>[...commonLints, ...appLints]),
      ])
      ..registerAssist(AddSelect.new);
  }
}
