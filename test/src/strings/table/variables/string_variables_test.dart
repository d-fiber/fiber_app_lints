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

import '../../../../support/strings/refusals.dart';

void main() {
  test('every language writes the same variables, in any order', () {
    // Arrange
    const csv =
        'group;id;en;fr\n'
        'add;summary;{i_tasks} tasks for {s_owner};{s_owner} a {i_tasks} tâches\n';

    // Act
    final string = StringTable.parse(csv).groups.single.strings.single;

    // Assert
    expect(string.variables.map((variable) => variable.name), ['tasks', 'owner']);
  });

  test('the variables follow the fallback when the first language is empty', () {
    // Arrange
    const csv = 'group;id;en;fr\nadd;title;;{i_tasks} Nouvelle tâche\n';

    // Act
    final string = StringTable.parse(csv).groups.single.strings.single;

    // Assert
    expect(string.variables, const [StringVariable(name: 'tasks', type: VariableType.integer)]);
  });

  test('a language without a variable of the fallback is refused, naming both', () {
    // Arrange
    const csv = 'group;id;en;fr\nhome;title;Hello;Bonjour\nadd;title;{i_tasks} New task;Nouvelle tâche\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(
      parse,
      throwsA(
        isA<MismatchedVariables>().having(
          (refusal) => refusal.message,
          'message',
          'Line 3: the fr text of add.title does not write {i_tasks}, which the en text writes: every '
              'language of a string writes the same variables.',
        ),
      ),
    );
  });

  test('a language with a variable the fallback lacks is refused', () {
    // Arrange
    const csv = 'group;id;en;fr\nadd;title;New task;{s_owner} Nouvelle tâche\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(
      parse,
      throwsA(
        isRefusal<MismatchedVariables>(['Line 2: the fr text of add.title writes {s_owner}', 'en text does not']),
      ),
    );
  });

  test('a variable with another type in another language is refused', () {
    // Arrange
    const csv = 'group;id;en;fr\nadd;title;{i_tasks} New task;{s_tasks} Nouvelle tâche\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(
      parse,
      throwsA(
        isRefusal<MismatchedVariables>([
          'Line 2: the fr text of add.title writes {s_tasks}, but the en text writes {i_tasks}',
          'same type in every language',
        ]),
      ),
    );
  });

  test('an unknown prefix is refused with the line, the key, the language and the variable', () {
    // Arrange
    const csv = 'group;id;en;fr\nhome;status;{b_isOn};{b_isOn}\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(
      parse,
      throwsA(
        isA<InvalidVariable>()
            .having((refusal) => refusal.mistake, 'mistake', isA<UnknownVariableType>())
            .having(
              (refusal) => refusal.message,
              'message',
              'Line 2: the en text of home.status writes the variable {b_isOn}, but "b" is not a type: write '
                  'one of s (String), i (int), d (double), ls (List<String>), li (List<int>), ld (List<double>) '
                  'before the _.',
            ),
      ),
    );
  });

  test('a reserved name is refused in the language that writes it', () {
    // Arrange
    const csv = 'group;id;en;fr\nhome;title;{s_name};{s_class}\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(
      parse,
      throwsA(
        isRefusal<InvalidVariable>([
          'Line 2: the fr text of home.title',
          '{s_class}',
          '"class" cannot name a parameter',
        ]),
      ),
    );
  });

  test('one name with two types in a text is refused', () {
    // Arrange
    const csv = 'group;id;en\nhome;title;{i_count} {d_count}\n';

    // Act
    StringTable parse() => StringTable.parse(csv);

    // Assert
    expect(
      parse,
      throwsA(isRefusal<InvalidVariable>(['Line 2: the en text of home.title', '{i_count} and as {d_count}'])),
    );
  });
}
