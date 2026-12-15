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
  test('a row without id is refused, naming the column', () {
    // Arrange
    const csv = 'group;id;en\ncommon;;Next\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(
      parse,
      throwsA(
        isA<MissingKeyCell>()
            .having((refusal) => refusal.column, 'column', KeyColumn.id)
            .having((refusal) => refusal.message, 'message', 'Line 2 has no id.'),
      ),
    );
  });

  test('a group named like a member of S is refused, listing them', () {
    // Arrange
    const csv = 'group;id;en\nlanguage_of;title;Title\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(
      parse,
      throwsA(
        isRefusal<GroupTakenByS>([
          '"language_of" would be S.languageOf',
          'S.current, S.languages, S.delegate, S.of, S.languageOf',
        ]),
      ),
    );
  });

  test('texts keep their spaces and missing cells are empty texts', () {
    // Arrange
    const csv = 'group;id;en;fr;de\ncommon;next; Next \n';

    // Act
    final string = StringTable.parse(csv).groups.single.strings.single;

    // Assert
    expect(string.texts, [' Next ', '', '']);
  });
}
