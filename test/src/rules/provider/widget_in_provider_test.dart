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

import 'package:fiber_app_lints/src/rules/provider/widget_in_provider.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(WidgetInProviderTest);
  });
}

@reflectiveTest
final class WidgetInProviderTest extends AppRuleTest {
  static const String _file = 'tasks/tasks_provider.dart';

  @override
  void setUp() {
    rule = WidgetInProvider();
    super.setUp();
  }

  Future<void> test_fieldsOfTheState() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class TasksState {
  Text? title;
  Color doneColor = const Color(0);
  IconData? icon;
  TextStyle? style;
  BoxDecoration? box;
  EdgeInsets? padding;
  InlineSpan? span;
  int count = 0;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''';
    return assertInFile(
      file: _file,
      code: code,
      at: <String>[
        'Text? ^title^;',
        'Color ^doneColor^ =',
        'IconData? ^icon^;',
        'TextStyle? ^style^;',
        'BoxDecoration? ^box^;',
        'EdgeInsets? ^padding^;',
        'InlineSpan? ^span^;',
      ],
    );
  }

  Future<void> test_membersOfTheProvider() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class TasksState {
  bool isDone = false;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

  static const Color accent = Color(0);

  Color get doneColor => const Color(1);

  set doneIcon(IconData icon) {}

  Widget buildTitle() => const Text('a');

  int get count => 0;
}
''';
    return assertInFile(
      file: _file,
      code: code,
      at: <String>[
        'Color ^accent^ =',
        'Color get ^doneColor^ =>',
        'set ^doneIcon^(',
        'Widget ^buildTitle^()',
      ],
    );
  }

  Future<void> test_insideOtherTypes() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class TasksState {
  List<Widget> rows = <Widget>[];
  Map<String, Color> colors = <String, Color>{};
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

  Future<Color> loadColor() async => const Color(0);

  Widget Function() get header => () => const Text('a');

  (int, IconData)? pair;
}
''';
    return assertInFile(
      file: _file,
      code: code,
      at: <String>[
        '> ^rows^ =',
        '> ^colors^ =',
        '> ^loadColor^()',
        'get ^header^ =>',
        ')? ^pair^;',
      ],
    );
  }

  Future<void> test_theMessageNamesTheExtension() async {
    // Arrange
    const code = '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class TasksState {
  BoxDecoration? box;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''';

    // Act
    await assertInFile(file: _file, code: code, at: <String>['^box^;']);

    // Assert
    final diagnostic = result.diagnostics.single;
    expect(diagnostic.message, "'box' gives a Decoration from the provider.");
    expect(diagnostic.correctionMessage, contains('TasksStateExtension'));
  }

  Future<void> test_extensionOfTheStateAllowed() => assertInFile(
    file: _file,
    code: '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class TasksState {
  bool isDone = false;
}

extension TasksStateExtension on TasksState {
  Color get doneColor => isDone ? const Color(1) : const Color(0);

  IconData get doneIcon => const IconData(1);

  Widget title() => const Text('a');
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''',
  );

  Future<void> test_leftToStateHoldsData() => assertInFile(
    file: _file,
    code: '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class TasksState {
  Stream<Widget>? rows;
  Widget Function()? header;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''',
  );

  Future<void> test_otherFiles() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class TasksState {
  Color doneColor = const Color(0);
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}

final class TaskColors {
  Color done = const Color(0);
}
''',
  );

  Future<void> test_otherClassesOfAProviderFile() => assertInFile(
    file: _file,
    code: '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class TaskColors {
  Color done = const Color(0);
}

final class TasksState {
  int count = 0;
}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());
}
''',
  );

  Future<void> test_privateExtensionAndMixinOfTheProvider() => assertInFile(
    file: _file,
    code: '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class TasksState {
  int count = 0;
}

mixin Tinted on ProviderNotifier<TasksState> {
  Color get tint => const Color(0);
}

final class TasksProvider extends ProviderNotifier<TasksState> with Tinted {
  TasksProvider() : super(TasksState());
}

extension on TasksState {
  Color get shade => const Color(1);
}

extension _Icons on TasksState {
  IconData get icon => const IconData(0);
}
''',
    at: <String>[
      'Color get ^tint^',
      'Color get ^shade^',
      'IconData get ^icon^',
    ],
  );
}
