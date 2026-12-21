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

import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:test/test.dart';

void main() {
  test('names the file of a part in snake case', () {
    // Arrange
    const parts = <ThemePart>[ThemePart.colors, ThemePart.segmentedControls, ThemePart.switches];

    // Act
    final paths = parts.map((part) => part.path).toList();

    // Assert
    expect(paths, <String>[
      'lib/src/common/theme/colors.dart',
      'lib/gen/widgets/styles/segmented_controls.g.dart',
      'lib/gen/widgets/styles/switches.g.dart',
    ]);
    expect(ThemePart.atPath('lib/gen/widgets/styles/segmented_controls.g.dart'), ThemePart.segmentedControls);
    expect(ThemePart.atPath('lib/src/common/theme/segmented_controls.dart'), isNull);
  });

  test('the surfaces, the buttons and the controls are styles that Theme does not hold', () {
    // Act
    const styles = ThemePart.styles;

    // Assert
    expect(styles, <ThemePart>[
      ThemePart.surfaces,
      ThemePart.buttons,
      ThemePart.switches,
      ThemePart.checkboxes,
      ThemePart.radios,
      ThemePart.segmentedControls,
    ]);
    expect(ThemePart.optional, <ThemePart>[ThemePart.springs]);
    expect(ThemePart.held, isNot(contains(ThemePart.switches)));
  });

  test('finds a style left in the folder of the theme by its former file', () {
    // Act
    final part = ThemePart.formerStyleAt('lib/src/common/theme/buttons.dart');

    // Assert
    expect(part, ThemePart.buttons);
    expect(ThemePart.formerStyleAt('lib/src/common/theme/colors.dart'), isNull);
  });
}
