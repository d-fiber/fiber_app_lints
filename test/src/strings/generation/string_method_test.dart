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
import 'package:fiber_app_lints/strings.dart';
import 'package:test/test.dart';

void main() {
  String write(String csv) => writeStrings(table: StringTable.parse(csv), csvPath: 'strings.csv');

  test('one variable gives a method with one positional parameter', () {
    // Arrange
    const csv = 'group;id;en;fr\nadd;title;{i_tasks} New task;{i_tasks} Nouvelle tâche\n';

    // Act
    final code = write(csv);

    // Assert
    expect(
      code,
      contains(
        '  /// {i_tasks} New task\n'
        '  String title(int tasks) => switch (_language ?? S.current) {\n'
        "    Language.fr => '\$tasks Nouvelle tâche',\n"
        "    _ => '\$tasks New task',\n"
        '  };\n',
      ),
    );
  });

  test('two variables give named and required parameters, in the order of the fallback', () {
    // Arrange
    const csv =
        'group;id;en;fr\n'
        'add;summary;{i_tasks} tasks for {s_owner};{s_owner} a {i_tasks} tâches\n';

    // Act
    final code = write(csv);

    // Assert
    expect(code, contains('String summary({required int tasks, required String owner}) =>'));
    expect(code, contains("Language.fr => '\$owner a \$tasks tâches',"));
    expect(code, contains("_ => '\$tasks tasks for \$owner',"));
  });

  test('a text the same in every language gives a method without a switch', () {
    // Arrange
    const csv = 'group;id;en;fr\nhome;count;{i_count};{i_count}\n';

    // Act
    final code = write(csv);

    // Assert
    expect(code, contains("String count(int count) => '\$count';"));
  });

  test('a string without variables keeps its getter', () {
    // Arrange
    const csv = 'group;id;en\nhome;title;Hello {name}\n';

    // Act
    final code = write(csv);

    // Assert
    expect(code, contains("String get title => 'Hello {name}';"));
  });

  test('each type is a parameter of its Dart type, a list joined by a comma and a space', () {
    // Arrange
    const csv =
        'group;id;en\n'
        'all;values;{s_name} {i_count} {d_price} {ls_names} {li_counts} {ld_prices}\n'
        'all;tasks;{li_counts} tasks\n';

    // Act
    final code = write(csv);

    // Assert
    expect(
      code,
      contains(
        'String values({\n'
        '    required String name,\n'
        '    required int count,\n'
        '    required double price,\n'
        '    required List<String> names,\n'
        '    required List<int> counts,\n'
        '    required List<double> prices,\n'
        '  })',
      ),
    );
    expect(code, contains(r"'$name $count $price ${names.join(', ')} ${counts.join(', ')} ${prices.join(', ')}'"));
    expect(code, contains(r"String tasks(List<int> counts) => '${counts.join(', ')} tasks';"));
  });

  test('a variable followed by a letter or a digit is braced, a repeated one shown each time', () {
    // Arrange
    const csv = 'group;id;en\nhome;size;{i_width}x{i_height}px, {i_width}\$\n';

    // Act
    final code = write(csv);

    // Assert
    expect(
      code,
      contains(r"String size({required int width, required int height}) => '${width}x${height}px, $width\$';"),
    );
  });

  test('the generated file parses without a diagnostic', () {
    // Arrange
    const csv =
        'group;id;en;fr\n'
        'add;title;{i_tasks} New task;{i_tasks} Nouvelle tâche\n'
        "add;names;It's {ls_names};C'est {ls_names}\n"
        'add;summary;{i_tasks} tasks for {s_owner};{s_owner} a {i_tasks} tâches\n';

    // Act
    final code = write(csv);

    // Assert
    expect(() => parseString(content: code), returnsNormally);
  });
}
