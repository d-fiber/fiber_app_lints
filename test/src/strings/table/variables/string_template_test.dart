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

void main() {
  test('each prefix gives its type', () {
    // Arrange
    const text = '{s_name} {i_count} {d_price} {ls_names} {li_counts} {ld_prices}';

    // Act
    final variables = StringTemplate.parse(text).variables;

    // Assert
    expect(variables, const [
      StringVariable(name: 'name', type: VariableType.text),
      StringVariable(name: 'count', type: VariableType.integer),
      StringVariable(name: 'price', type: VariableType.decimal),
      StringVariable(name: 'names', type: VariableType.texts),
      StringVariable(name: 'counts', type: VariableType.integers),
      StringVariable(name: 'prices', type: VariableType.decimals),
    ]);
  });

  test('the name is written in lowerCamelCase', () {
    // Arrange
    const text = 'Hello {s_first_name}';

    // Act
    final variables = StringTemplate.parse(text).variables;

    // Assert
    expect(variables, const [StringVariable(name: 'firstName', type: VariableType.text)]);
  });

  test('a variable written twice is one variable, in the order it first appears', () {
    // Arrange
    const text = '{s_owner}: {i_tasks} tasks, {i_tasks} left for {s_owner}';

    // Act
    final template = StringTemplate.parse(text);

    // Assert
    expect(template.variables.map((variable) => variable.name), ['owner', 'tasks']);
    expect(template.parts.whereType<VariablePart>(), hasLength(4));
  });

  test('braces of another shape stay text', () {
    // Arrange
    const text = 'Hello {name}, {} { } {1_x} {s_} {_x} {s-x} { s_x } }{';

    // Act
    final template = StringTemplate.parse(text);

    // Assert
    expect(template.variables, isEmpty);
    expect(template.parts.single, isA<LiteralPart>().having((part) => part.text, 'text', text));
  });

  test('a prefix that names no type is refused, the bool included', () {
    // Arrange
    const texts = ['{b_isOn}', '{x_count}', '{S_name}'];

    // Act
    final mistakes = texts
        .map(
          (text) => () {
            try {
              StringTemplate.parse(text);
              return null;
            } on VariableMistake catch (mistake) {
              return mistake;
            }
          }(),
        )
        .toList();

    // Assert
    expect(mistakes, everyElement(isA<UnknownVariableType>()));
    expect(
      mistakes.first!.reason,
      'writes the variable {b_isOn}, but "b" is not a type: write one of s (String), i (int), d (double), '
      'ls (List<String>), li (List<int>), ld (List<double>) before the _',
    );
  });

  test('a reserved word or a type cannot name the variable', () {
    // Arrange
    const texts = ['{s_class}', '{i_int}', '{d_double}', '{s_required}', '{s_hash_code}'];

    // Act
    final names = texts
        .map(
          (text) => () {
            try {
              StringTemplate.parse(text);
              return null;
            } on InvalidVariableName catch (mistake) {
              return mistake.name;
            }
          }(),
        )
        .toList();

    // Assert
    expect(names, ['class', 'int', 'double', 'required', 'hashCode']);
  });

  test('one name with two types is refused', () {
    // Arrange
    const text = '{i_count} and {s_count}';

    // Act
    StringTemplate parse() => StringTemplate.parse(text);

    // Assert
    expect(
      parse,
      throwsA(
        isA<VariableWithTwoTypes>().having(
          (mistake) => mistake.reason,
          'reason',
          'writes the variable count as {i_count} and as {s_count}: a variable has one type',
        ),
      ),
    );
  });
}
