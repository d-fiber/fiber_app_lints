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

import 'package:fiber_app_lints/src/rules/strings/no_hardcoded_text.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoHardcodedTextTest);
  });
}

@reflectiveTest
final class NoHardcodedTextTest extends AppRuleTest {
  @override
  void setUp() {
    rule = NoHardcodedText();
    super.setUp();
  }

  Future<void> test_textWidget() async {
    // Arrange
    final code = source("const title = Text('Tasks');");

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: "'Tasks'")]);
  }

  Future<void> test_namedTextParameter() async {
    // Arrange
    final code = source(
      "const field = InputDecoration(hintText: 'Search a task');",
    );

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: "'Search a task'")]);
  }

  Future<void> test_oneLanguageIsStillReported() async {
    // Arrange
    final code = source("const tip = Tooltip(message: 'Ajouter');");

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: "'Ajouter'")]);
  }

  Future<void> test_interpolationWithWords() async {
    // Arrange
    final code = source(r"Text total(int count) => Text('Total: $count');");

    // Assert
    await assertDiagnostics(code, [
      at(code: code, literal: r"'Total: $count'"),
    ]);
  }

  Future<void> test_bothBranchesOfAConditional() async {
    // Arrange
    final code = source(
      "Text state(bool isDone) => Text(isDone ? 'Done' : 'Open');",
    );

    // Assert
    await assertDiagnostics(code, [
      at(code: code, literal: "'Done'"),
      at(code: code, literal: "'Open'"),
    ]);
  }

  Future<void> test_adjacentStringsOnce() async {
    // Arrange
    final code = source("const title = Text('Your ' 'tasks');");

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: "'Your ' 'tasks'")]);
  }

  Future<void> test_textOfS() async {
    // Arrange
    final code = source('''
final class S {
  static String get title => 'Tasks';
}

Text title() => Text(S.title);
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_valueAroundTheWordsOfS() async {
    // Arrange
    final code = source(r'''
const String total = 'Total';

Text line(int count) => Text('$total: $count');
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_noLetter() async {
    // Arrange
    final code = source("const separator = Text(' • ');");

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_parameterThatIsNotText() async {
    // Arrange
    final code = source('''
const logo = Image.asset('assets/images/logo.png');
const language = DropdownMenuItem<String>(value: 'french');
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_textParameterOfAnotherClass() async {
    // Arrange
    final code = source('''
final class Log {
  const Log({required this.message});
  final String message;
}

const entry = Log(message: 'Task saved');
const empty = Text('');
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_textParameterOfAnAppWidget() async {
    // Arrange
    final code = source('''
final class Badge extends Widget {
  const Badge({required this.label});
  final String label;
}

const badge = Badge(label: 'New');
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: "'New'")]);
  }

  Future<void> test_messageShowsTheTextWithoutItsQuotes() async {
    // Arrange
    final code = source(r"""
const raw = Text(r'Raw tasks');
const long = Text('''Long tasks''');
const joined = Text('Your ' "tasks");
Text total(int count) => Text('Total: ${count}');
""");

    // Assert
    await assertDiagnostics(code, [
      lint(
        code.indexOf("r'Raw"),
        "r'Raw tasks'".length,
        messageContainsAll: [_startingWith("'Raw tasks' is shown")],
      ),
      lint(
        code.indexOf("'''Long"),
        "'''Long tasks'''".length,
        messageContainsAll: [_startingWith("'Long tasks' is shown")],
      ),
      lint(
        code.indexOf("'Your '"),
        """'Your ' "tasks\"""".length,
        messageContainsAll: [_startingWith("'Your tasks' is shown")],
      ),
      lint(
        code.indexOf("'Total"),
        r"'Total: ${count}'".length,
        messageContainsAll: [_startingWith(r"'Total: ${count}' is shown")],
      ),
    ]);
  }

  Future<void> test_richTextAndSemantics() async {
    // Arrange
    _addPainting();
    final code = source(r"""
import 'package:flutter/painting.dart';

const span = TextSpan(text: 'Hello');
const icon = Text('', semanticsLabel: 'Close');
""");

    // Assert
    await assertDiagnostics(code, [
      at(code: code, literal: "'Hello'"),
      at(code: code, literal: "'Close'"),
    ]);
  }

  Future<void> test_keysAndTagsAreNotText() async {
    // Arrange
    _addPainting();
    final code = source(r"""
import 'package:flutter/painting.dart';

const key = ValueKey<String>('tasks');
const hero = Hero(tag: 'task', child: Text(''));
""");

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_textBuiltWithPlus() async {
    // Arrange
    final code = source(
      "Text hello(String name) => Text('Hello ' + name + '!');",
    );

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: "'Hello '")]);
  }

  Future<void> test_eachCaseOfASwitch() async {
    // Arrange
    final code = source('''
Text state(bool isDone) => Text(switch (isDone) {
  true => 'Done',
  false => 'Open',
});
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, literal: "'Done'"),
      at(code: code, literal: "'Open'"),
    ]);
  }

  Future<void> test_unresolvedCode() async {
    // Arrange
    final code = source("final title = Missing(label: 'Tasks');\n");

    // Act
    final unit = await resolveFile(
      newFile('$testPackageLibPath/missing.dart', code).path,
    );

    // Assert
    expect(
      unit.diagnostics.where(
        (diagnostic) => diagnostic.diagnosticCode == NoHardcodedText.code,
      ),
      isEmpty,
    );
  }

  void _addPainting() => newFile('/package/flutter/lib/painting.dart', '''
import 'src/widgets/framework.dart';

class TextSpan {
  const TextSpan({this.text});
  final String? text;
}

class ValueKey<T> {
  const ValueKey(this.value);
  final T value;
}

class Hero extends Widget {
  const Hero({required this.tag, required this.child});
  final Object tag;
  final Widget child;
}
''');

  Future<void> test_textReturnedByACallback() async {
    // Arrange
    final code = source('''
final class Field extends Widget {
  const Field({this.validator, this.onChanged});
  final String? Function(String? value)? validator;
  final void Function(String value)? onChanged;
}

final field = Field(
  validator: (value) => value == null ? 'Enter a title' : null,
);

final other = Field(
  validator: (value) {
    if (value == null) {
      return 'Too short';
    }
    return null;
  },
);
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, literal: "'Enter a title'"),
      at(code: code, literal: "'Too short'"),
    ]);
  }

  Future<void> test_callbacksThatGiveNoText() async {
    // Arrange
    final code = source('''
final class Field extends Widget {
  const Field({this.validator, this.keyOf});
  final String? Function(String? value)? validator;
  final Object Function(String value)? keyOf;
}

String describe(String? Function() build) => build() ?? '';

final field = Field(
  keyOf: (value) => 'task',
  validator: (value) {
    final List<String> names = <String>['a'].map((name) {
      return 'Name';
    }).toList();
    return names.isEmpty ? null : null;
  },
);

final text = describe(() => 'Not given to a widget');
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_callbacksThatGiveANameForTheCode() async {
    // Arrange
    final code = source('''
final class Field extends Widget {
  const Field({
    this.keyOf,
    this.heroTagOf,
    this.routeNameOf,
    this.restorationIdOf,
    this.validator,
    this.labelBuilder,
  });
  final String Function(int index)? keyOf;
  final String Function(int index)? heroTagOf;
  final String Function(int index)? routeNameOf;
  final String Function(int index)? restorationIdOf;
  final String? Function(String? value)? validator;
  final String Function(int index)? labelBuilder;
}

final field = Field(
  keyOf: (index) => 'task-key',
  heroTagOf: (index) => 'task-hero',
  routeNameOf: (index) => 'task-route',
  restorationIdOf: (index) => 'task-restore',
  validator: (value) => 'Enter a title',
  labelBuilder: (index) => 'Task',
);
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, literal: "'Enter a title'"),
      at(code: code, literal: "'Task'"),
    ]);
  }

  /// A message that starts with [text].
  Pattern _startingWith(String text) => RegExp('^${RegExp.escape(text)}');

  Future<void> test_aStringMethodOnTheText() async {
    // Arrange
    final code = source("final title = Text('tasks'.toUpperCase());\n");

    // Assert
    await assertDiagnostics(code, [at(code: code, literal: "'tasks'")]);
  }

  Future<void> test_textOfACallbackThroughASwitchOrIfNull() async {
    // Arrange
    final code = source('''
final class Field extends Widget {
  const Field({this.validator});
  final String? Function(String? value)? validator;
}

final a = Field(validator: (v) => switch (v) { null => 'Required', _ => null });
final b = Field(validator: (v) => v ?? 'Missing');
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, literal: "'Required'"),
      at(code: code, literal: "'Missing'"),
    ]);
  }

  Future<void> test_generatedFileIsNotReported() async {
    // Arrange
    final file = newFile(
      '$testPackageLibPath/gen/app_routes.g.dart',
      source("const title = Text('Page not found');\n"),
    );

    // Assert
    await assertDiagnosticsInFile(file.path, []);
  }
}
