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

import 'package:fiber_app_lints/src/rules/feature/duplicate_widget_across_features.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(DuplicateWidgetAcrossFeaturesTest);
  });
}

@reflectiveTest
final class DuplicateWidgetAcrossFeaturesTest extends AppRuleTest {
  @override
  void setUp() {
    rule = DuplicateWidgetAcrossFeatures();
    super.setUp();
  }

  String _control({required String name, required String field, required String item}) => source('''
final class $name extends StatelessWidget {
  final List<String> $field;

  const $name({required this.$field});

  Widget build(BuildContext context) {
    String firstOf(List<String> values) => values.first;
    for (final $item in $field) {
      if ($item.isEmpty) return Text($item);
    }
    return Tooltip(message: firstOf($field), child: SizedBox(child: Text($field.map(($item) => $item).first)));
  }
}
''');

  String _banner({required String name, required String text, required double width}) => source('''
final class $name extends StatelessWidget {
  final String message;

  const $name({required this.message});

  Widget build(BuildContext context) {
    return SizedBox(
      width: $width,
      child: Tooltip(
        message: '$text',
        child: SizedBox(child: SizedBox(child: Tooltip(message: message, child: Text(message)))),
      ),
    );
  }
}
''');

  Future<void> test_sameWidgetWithOtherNames() {
    // Arrange
    newFile(
      '$testPackageLibPath/src/features/contacts/widgets/filter_control.dart',
      _control(name: 'FilterControl', field: 'labels', item: 'label'),
    );

    // Assert
    return assertInFile(
      file: 'src/features/weather/widgets/city_picker.dart',
      code: _control(name: 'CityPicker', field: 'names', item: 'name'),
      at: <String>['final class ^CityPicker^'],
    );
  }

  Future<void> test_nearlyTheSameWidget() {
    // Arrange
    newFile(
      '$testPackageLibPath/src/features/cart/widgets/paid_banner.dart',
      _banner(name: 'PaidBanner', text: 'Paid', width: 1),
    );

    // Assert
    return assertInFile(
      file: 'src/features/chat/widgets/pending_banner.dart',
      code: _banner(name: 'PendingBanner', text: 'Pending', width: 2),
      at: <String>['final class ^PendingBanner^'],
    );
  }

  Future<void> test_sameWidgetInOneFeature() {
    // Arrange
    newFile(
      '$testPackageLibPath/src/features/contacts/widgets/filter_control.dart',
      _control(name: 'FilterControl', field: 'labels', item: 'label'),
    );

    // Assert
    return assertInFile(
      file: 'src/features/contacts/widgets/sort_control.dart',
      code: _control(name: 'SortControl', field: 'names', item: 'name'),
    );
  }

  Future<void> test_smallOrDifferentWidgets() {
    // Arrange
    newFile(
      '$testPackageLibPath/src/features/cart/widgets/title.dart',
      source('''
final class CartTitle extends StatelessWidget {
  final String title;

  const CartTitle({required this.title});

  Widget build(BuildContext context) => Text(title);
}
'''),
    );
    newFile(
      '$testPackageLibPath/src/features/cart/widgets/paid_banner.dart',
      _banner(name: 'PaidBanner', text: 'Paid', width: 1),
    );
    final code = source('''
final class ChatTitle extends StatelessWidget {
  final String title;

  const ChatTitle({required this.title});

  Widget build(BuildContext context) => Text(title);
}

final class ChatBanner extends StatelessWidget {
  final String message;

  const ChatBanner({required this.message});

  Widget build(BuildContext context) {
    return Tooltip(message: message, child: Text(message));
  }
}
''');

    // Assert
    return assertInFile(file: 'src/features/chat/widgets/chat_title.dart', code: code);
  }

  Future<void> test_widgetOfAView() {
    // Arrange
    newFile(
      '$testPackageLibPath/src/features/contacts/widgets/filter_control.dart',
      _control(name: 'FilterControl', field: 'labels', item: 'label'),
    );

    // Assert
    return assertInFile(
      file: 'src/common/widgets/choice_control.dart',
      code: _control(name: 'ChoiceControl', field: 'names', item: 'name'),
    );
  }
}
