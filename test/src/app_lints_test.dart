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

import 'package:fiber_app_lints/src/analysis/project/app_only_rule.dart';
import 'package:fiber_app_lints/src/app_lints.dart';
import 'package:fiber_app_lints/src/rules/imports/services_only_import.dart';
import 'package:fiber_lint/fiber_lint.dart';
import 'package:test/test.dart';

void main() {
  test('the rules about provider run in any package', () {
    // Assert
    expect(
      providerLints.map((lint) => lint.rule.name),
      unorderedEquals(<String>[
        'stale_provider_read',
        'prefer_provider_select',
        'select_builder_mismatch',
        'select_mutable_object',
        'untyped_provider_builder',
        'unstored_subscription',
        'unguarded_notify',
        'unremoved_listener',
      ]),
    );
  });

  test('services_only_import is a rule of the app', () {
    // Assert
    expect(appLints.map((lint) => lint.rule), contains(isA<ServicesOnlyImport>()));
  });

  test('the opt-in rules are unguarded_notify, unremoved_listener and the naming rules of fiber_lint', () {
    // Act
    final optIn = <Lint>[
      ...providerLints,
      ...commonLints,
      ...appLints,
    ].where((lint) => lint.isOptIn).map((lint) => lint.rule.name);

    // Assert
    expect(
      optIn,
      unorderedEquals(<String>[
        'unguarded_notify',
        'unremoved_listener',
        'no_watch_word',
        'no_scoped_verb',
        'root_selectors',
        'initialized_flag',
        'no_open_word',
      ]),
    );
  });

  test('every rule of the app keeps its fixes and its opt-in once wrapped', () {
    // Act
    final wrapped = AppOnlyRule.all(appLints);

    // Assert
    for (var index = 0; index < appLints.length; index++) {
      expect(wrapped[index].rule, isA<AppOnlyRule>());
      expect(wrapped[index].rule.name, appLints[index].rule.name);
      expect(wrapped[index].fixes, appLints[index].fixes);
    }
  });
}
