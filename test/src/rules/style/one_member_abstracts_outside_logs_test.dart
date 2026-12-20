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

import 'package:fiber_app_lints/src/rules/style/one_member_abstracts_outside_logs.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(OneMemberAbstractsOutsideLogsTest);
  });
}

@reflectiveTest
final class OneMemberAbstractsOutsideLogsTest extends AppRuleTest {
  @override
  void setUp() {
    rule = OneMemberAbstractsOutsideLogs();
    super.setUp();
  }

  Future<void> test_aGroupOfLogMessages() => assertInFile(
    file: 'src/features/catalog/catalog/catalog_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

@Log(tag: 'catalog')
abstract final class CatalogLogs {
  @InfoLog('Catalog entry opened.')
  void opened({required String entry});
}
''',
  );

  Future<void> test_oneMethodElsewhere() => assertInFile(
    file: 'src/common/extensions/sorter.dart',
    code: '''
abstract final class Sorter {
  void sort(List<int> values);
}

abstract class Named {
  String get name;
  void rename(String name);
}

abstract class Counter {
  int count = 0;
  void increment();
}

abstract class Base {
  void run();
}

abstract class Child implements Base {
  void walk();
}

final class Plain {
  void run() {}
}
''',
    at: <String>['abstract final class ^Sorter^', 'abstract class ^Base^'],
  );
}
