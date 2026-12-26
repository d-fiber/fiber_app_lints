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
  test('reads the strings by group, the same id allowed in two groups', () {
    // Arrange
    const csv =
        'group;id;en;fr\n'
        'common;next;Next;Suivant\n'
        'auth;next;Next;Suivant\n';

    // Act
    final table = StringTable.parse(csv);

    // Assert
    expect(table.languages, ['en', 'fr']);
    expect(table.groups.map((group) => group.name).toList(), ['common', 'auth']);
    expect(
      [
        for (final group in table.groups)
          for (final string in group.strings) [string.id, ...string.texts],
      ],
      [
        ['next', 'Next', 'Suivant'],
        ['next', 'Next', 'Suivant'],
      ],
    );
  });

  test('refuses an id twice in the same group', () {
    // Arrange
    const csv =
        'group;id;en\n'
        'auth;next;Next\n'
        'auth;next;Continue\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(parse, throwsA(isRefusal<DuplicateId>(['already in the group "auth"'])));
  });

  test('turns snake_case names into camelCase members', () {
    // Arrange
    const csv = 'group;id;en\nsign_up;email_hint;E-mail\n';

    // Act
    final table = StringTable.parse(csv);

    // Assert
    expect(table.groups.single.name, 'signUp');
    expect(table.groups.single.strings.single.id, 'emailHint');
  });

  test('refuses a header that does not start with group;id', () {
    // Arrange
    const csv = 'Comment;id;en\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(parse, throwsA(isA<InvalidHeader>()));
  });

  test('refuses an id that cannot name a Dart member', () {
    // Arrange
    const csv = 'group;id;en\ncommon;1st;First\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(parse, throwsA(isA<InvalidKeyName>()));
  });

  test('refuses two names of the same language', () {
    // Arrange
    const csv = 'group;id;pt_BR;pt-br\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(parse, throwsA(isA<RepeatedLanguage>()));
  });

  test('knows the row of each string, to remove it', () {
    // Arrange
    final table = StringTable.parse(
      'group;id;en\n'
      'common;next;Next\n'
      '\n'
      'auth;sign_up;Sign up\n',
    );
    const key = StringKey(group: GroupName('auth'), id: StringId('signUp'));

    // Act
    final row = table.rows[key];

    // Assert
    expect(row?.line, 4);
    expect(row?.cells, ['auth', 'sign_up', 'Sign up']);
  });

  test('counts the strings of every group', () {
    // Arrange
    const csv = 'group;id;en\na;x;X\nb;x;X\na;y;Y\n';

    // Act
    final table = StringTable.parse(csv);

    // Assert
    expect(table.stringCount, 3);
    expect(table.groups.map((group) => group.strings.length).toList(), [2, 1]);
  });

  test('refuses a file with blank rows only', () {
    // Arrange
    const csv = '\n\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(parse, throwsA(isRefusal<EmptyCsvFile>(['The CSV file is empty.'])));
  });

  test('refuses a row with more cells than the header', () {
    // Arrange
    const csv = 'group;id;en\ncommon;greeting;Hello; you\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(
      parse,
      throwsA(isRefusal<TooManyCells>(['Line 2 has 4 cells, but the header has 3: quote a text that holds a ;.'])),
    );
  });

  test('refuses a group named like a name the code of S reads', () {
    // Arrange
    const csv = 'group;id;en\nint;count;Count\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(
      parse,
      throwsA(
        isRefusal<GroupTakenByS>([
          'Line 2: the group "int" would be S.int, which would hide the name int that the code of S reads '
              '(int, identical): rename the group.',
        ]),
      ),
    );
  });
}
