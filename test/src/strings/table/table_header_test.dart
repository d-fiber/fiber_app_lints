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

import 'package:fiber_app_lints/strings.dart';
import 'package:test/test.dart';

import '../../../support/strings/refusals.dart';

void main() {
  test('an empty language between two others is refused as empty', () {
    // Arrange
    const csv = 'group;id;en;;fr\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(parse, throwsA(isRefusal<EmptyLanguage>(['Line 1', 'empty'])));
  });

  test('a language a Locale cannot hold is refused with its line', () {
    // Arrange
    const csv = '\n\ngroup;id;english\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(
      parse,
      throwsA(
        isA<UnsupportedLanguageColumn>()
            .having((refusal) => refusal.message, 'message', contains('Line 3'))
            .having((refusal) => refusal.cause.name, 'name', 'english'),
      ),
    );
  });

  test('a comma separated header gets a hint about ;', () {
    // Arrange
    const csv = 'group,id,en\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(parse, throwsA(isRefusal<InvalidHeader>(['separated by ;'])));
  });

  test('a header that only misses its languages gets no comma hint', () {
    // Arrange
    const csv = 'group;id\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(
      parse,
      throwsA(isA<InvalidHeader>().having((refusal) => refusal.message, 'message', isNot(contains('separated by')))),
    );
  });
}
