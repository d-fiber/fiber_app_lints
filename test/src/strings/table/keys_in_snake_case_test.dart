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

import 'package:fiber_app_lints/src/strings/table/reading/keys_in_snake_case.dart';
import 'package:fiber_app_lints/src/strings/table/reading/string_table_exception.dart';
import 'package:test/test.dart';

void main() {
  test('writes the groups and the ids in snake_case', () {
    // Arrange
    const csv = 'group;id;en;fr\nauth;signIn;Sign in;Connexion\nsignUp;title;Sign up;Inscription\n';

    // Act
    final rewritten = keysInSnakeCase(csv);

    // Assert
    expect(rewritten, 'group;id;en;fr\nauth;sign_in;Sign in;Connexion\nsign_up;title;Sign up;Inscription\n');
  });

  test('keeps the texts, the quoted cells and the line breaks', () {
    // Arrange
    const csv = 'group;id;en\r\ncommon;sign-in;"Sign;\nin"\r\ncommon;ok;signIn\r\n';

    // Act
    final rewritten = keysInSnakeCase(csv);

    // Assert
    expect(rewritten, 'group;id;en\r\ncommon;sign_in;"Sign;\nin"\r\ncommon;ok;signIn\r\n');
  });

  test('leaves a key whose snake_case form is still refused', () {
    // Arrange
    const csv = 'group;id;en\ncommon;2fa;Code\n';

    // Act
    final rewritten = keysInSnakeCase(csv);

    // Assert
    expect(identical(rewritten, csv), isTrue);
  });

  test('a strings file in snake_case is accepted', () {
    // Arrange
    const csv = 'group;id;en\nauth;sign_in;Sign in\n';

    // Act
    void check() => requireKeysInSnakeCase(csv);

    // Assert
    expect(check, returnsNormally);
  });

  test('a group or an id that is not in snake_case is refused with its snake_case form', () {
    // Arrange
    const csvs = <String>['group;id;en\ncommon;signIn;Sign in\n', 'group;id;en\nsignUp;title;Sign up\n'];

    // Act
    final checks = csvs
        .map(
          (csv) =>
              () => requireKeysInSnakeCase(csv),
        )
        .toList();

    // Assert
    expect(
      checks.first,
      throwsA(isA<InvalidKeyName>().having((error) => error.message, 'message', contains('"sign_in"'))),
    );
    expect(
      checks.last,
      throwsA(isA<InvalidKeyName>().having((error) => error.message, 'message', contains('"sign_up"'))),
    );
  });
}
