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

import 'package:fiber_app_lints/src/rules/view/callback_naming.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(CallbackNamingTest);
  });
}

@reflectiveTest
final class CallbackNamingTest extends AppRuleTest {
  @override
  void setUp() {
    rule = CallbackNaming();
    super.setUp();
  }

  Future<void> test_callbacksWithoutOn() => assertInFile(
    file: 'tasks/widgets/task_tile.dart',
    code: source('''
import 'dart:async';

typedef Tapped = void Function();

final class TaskTile extends StatelessWidget {
  final void Function() remove;
  final void Function(bool value)? toggled;
  final Future<void> Function() refresh;
  final FutureOr<void> Function() save;
  final Tapped tap;
  final void Function() _hidden;

  const TaskTile({
    required this.remove,
    required this.toggled,
    required this.refresh,
    required this.save,
    required this.tap,
    required void Function() hidden,
  }) : _hidden = hidden;
}
'''),
    at: <String>[
      'void Function() ^remove^;',
      'void Function(bool value)? ^toggled^;',
      'Future<void> Function() ^refresh^;',
      'FutureOr<void> Function() ^save^;',
      'Tapped ^tap^;',
      'void Function() ^_hidden^;',
    ],
  );

  Future<void> test_callbacksWithOn() => assertInFile(
    file: 'tasks/widgets/task_tile.dart',
    code: source('''
final class TaskTile extends StatelessWidget {
  final void Function() onRemove;
  final void Function(bool value)? onChanged;
  final void Function() _onHide;

  const TaskTile({
    required this.onRemove,
    required this.onChanged,
    required void Function() onHide,
  }) : _onHide = onHide;
}
'''),
  );

  Future<void> test_functionsThatGiveAValue() => assertInFile(
    file: 'tasks/widgets/task_list.dart',
    code: source('''
final class TaskList extends StatelessWidget {
  final Widget Function(BuildContext context, int index) itemBuilder;
  final String? Function(String? value) validator;
  final Future<int> Function() count;
  final String title;
  final bool online;

  const TaskList({
    required this.itemBuilder,
    required this.validator,
    required this.count,
    required this.title,
    required this.online,
  });
}
'''),
  );

  Future<void> test_notAWidget() => assertInFile(
    file: 'tasks/task_sorter.dart',
    code: source('''
final class TaskSorter {
  final void Function() done;
  static void Function() last = () {};

  const TaskSorter({required this.done});
}

final class Tile extends StatelessWidget {
  static void Function() reset = () {};

  const Tile();
}
'''),
  );

  Future<void> test_generatedFile() => assertInFile(
    file: 'tasks/widgets/task_tile.g.dart',
    code: source('''
final class TaskTile extends StatelessWidget {
  final void Function() remove;

  const TaskTile({required this.remove});
}
'''),
  );

  Future<void> test_aliasesAndSeveralVariables() => assertInFile(
    file: 'tasks/widgets/task_tile.dart',
    code: source('''
typedef VoidCallback = void Function();
typedef ValueChanged<T> = void Function(T value);

final class TaskTile extends StatelessWidget {
  final VoidCallback remove;
  final ValueChanged<bool> onToggle, toggled;
  final dynamic Function() anything;

  const TaskTile({
    required this.remove,
    required this.onToggle,
    required this.toggled,
    required this.anything,
  });
}
'''),
    at: <String>['VoidCallback ^remove^;', 'onToggle, ^toggled^;'],
  );

  Future<void> test_aMixinOfAWidget() => assertInFile(
    file: 'tasks/widgets/task_tile.dart',
    code: source('''
mixin Removable on StatelessWidget {
  late final void Function() remove;
}

mixin Counting {
  late final void Function() count;
}
'''),
    at: <String>['void Function() ^remove^;'],
  );
}
