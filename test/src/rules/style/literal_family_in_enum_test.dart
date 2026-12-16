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

import 'package:fiber_app_lints/src/rules/style/literal_family_in_enum.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(LiteralFamilyInEnumTest);
    defineReflectiveTests(LiteralFamilyInEnumUnderWidgetsTest);
  });
}

@reflectiveTest
final class LiteralFamilyInEnumTest extends AppRuleTest {
  static const String _id = '''
final class AnalytikaId {
  const AnalytikaId(this.name);

  final String name;
}
''';

  @override
  void setUp() {
    rule = LiteralFamilyInEnum();
    super.setUp();
  }

  Future<void> test_family() {
    const code =
        '''
$_id
const List<AnalytikaId> ids = <AnalytikaId>[
  AnalytikaId('save_task'),
  AnalytikaId('save_task2'),
];
''';
    return assertInFile(
      file: 'tasks/add_task/add_task_view.dart',
      code: code,
      at: <String>["^AnalytikaId('save_task')^,", "^AnalytikaId('save_task2')^,"],
    );
  }

  Future<void> test_theTheme() => assertInFile(
    file: 'src/common/theme/fonts.dart',
    code: '$_id\nconst List<AnalytikaId> ids = <AnalytikaId>[AnalytikaId(\'a\'), AnalytikaId(\'b\')];\n',
  );

  Future<void> test_oneValue() => assertInFile(
    file: 'tasks/add_task/add_task_view.dart',
    code:
        '''
$_id
const AnalytikaId id = AnalytikaId('save_task');
''',
  );

  Future<void> test_inAnEnum() => assertInFile(
    file: 'tasks/add_task/add_task_provider.dart',
    code:
        '''
$_id
enum AddTaskAction {
  save(AnalytikaId('save_task')),
  saveAgain(AnalytikaId('save_task2'));

  final AnalytikaId analytikaId;

  const AddTaskAction(this.analytikaId);
}
''',
  );

  Future<void> test_aClassOfMaterialUi() => assertInFile(
    file: 'tasks/add_task/add_task_view.dart',
    code: source('''
const List<InputDecoration> decorations = <InputDecoration>[
  InputDecoration(hintText: 'save_task'),
  InputDecoration(hintText: 'save_task2'),
];
'''),
  );

  Future<void> test_notLiterals() => assertInFile(
    file: 'tasks/add_task/add_task_view.dart',
    code:
        '''
$_id
List<AnalytikaId> ids(String name) => <AnalytikaId>[
  AnalytikaId(name),
  AnalytikaId(name),
];
''',
  );

  Future<void> test_familyAcrossTheScreen() {
    newFile('$testPackageLibPath/tasks/add_task/widgets/save_button.dart', """
import '../add_task_view.dart';

const AnalytikaId id = AnalytikaId('save_task2');
""");
    const code =
        '''
$_id
const AnalytikaId id = AnalytikaId('save_task');
''';
    return assertInFile(
      file: 'tasks/add_task/add_task_view.dart',
      code: code,
      at: <String>["= ^AnalytikaId('save_task')^;"],
    );
  }

  Future<void> test_familyOutsideTheScreen() {
    newFile('$testPackageLibPath/tasks/add_task/add_task_view.dart', """
$_id
const AnalytikaId id = AnalytikaId('save_task');
""");
    return assertInFile(
      file: 'tasks/add_task/add_task_provider.dart',
      code: '''
import 'add_task_view.dart';

const AnalytikaId other = AnalytikaId('save_task2');
''',
    );
  }

  Future<void> test_negativeNumbers() {
    const code = '''
final class Step {
  const Step(this.value);

  final int value;
}

const List<Step> steps = <Step>[Step(-1), Step(1)];
''';
    return assertInFile(file: 'tasks/add_task/add_task_view.dart', code: code, at: <String>['^Step(-1)^', '^Step(1)^']);
  }

  Future<void> test_namedArgumentsAndNamedConstructors() {
    const code = '''
final class Tag {
  const Tag({required this.name, this.level = 0});

  const Tag.debug(this.name) : level = 1;

  final String name;
  final int level;
}

const Tag save = Tag(name: 'save', level: 2);
const Tag draft = Tag.debug('draft');
''';
    return assertInFile(
      file: 'tasks/add_task/add_task_view.dart',
      code: code,
      at: <String>["^Tag(name: 'save', level: 2)^", "^Tag.debug('draft')^"],
    );
  }

  Future<void> test_collectionsOfValuesAreNotLiterals() => assertInFile(
    file: 'tasks/add_task/add_task_view.dart',
    code: '''
final class Tags {
  const Tags(this.names);

  final List<String> names;
}

List<Tags> tags(String name) => <Tags>[
  Tags(<String>[name]),
  Tags(<String>[name, 'draft']),
];
''',
  );

  Future<void> test_enumValuesAreNotLiterals() => assertInFile(
    file: 'tasks/add_task/add_task_view.dart',
    code: '''
enum Kind { save, draft }

final class Tag {
  const Tag(this.kind);

  final Kind kind;
}

const List<Tag> tags = <Tag>[Tag(Kind.save), Tag(Kind.draft)];
''',
  );

  Future<void> test_namedConstructorAcrossTheScreen() {
    newFile('$testPackageLibPath/tasks/add_task/widgets/save_button.dart', """
import '../add_task_view.dart';

const AnalytikaId id = AnalytikaId.named('save_task2');
""");
    const code = '''
final class AnalytikaId {
  const AnalytikaId(this.name);

  const AnalytikaId.named(this.name);

  final String name;
}

const AnalytikaId id = AnalytikaId('save_task');
''';
    return assertInFile(
      file: 'tasks/add_task/add_task_view.dart',
      code: code,
      at: <String>["= ^AnalytikaId('save_task')^;"],
    );
  }

  Future<void> test_valuesOfDartAndFlutter() => assertInFile(
    file: 'tasks/add_task/add_task_view.dart',
    code: '''
const List<Duration> delays = <Duration>[
  Duration(seconds: 1),
  Duration(seconds: 2),
];
const List<Uri> links = <Uri>[];
''',
  );

  Future<void> test_aGeneratedFileOfTheScreenIsNotCounted() {
    newFile(
      '$testPackageLibPath/tasks/add_task/widgets/save_button.g.dart',
      "import '../add_task_view.dart';\n\n"
          "const AnalytikaId id = AnalytikaId('generated');\n",
    );
    return assertInFile(
      file: 'tasks/add_task/add_task_view.dart',
      code: "$_id\nconst AnalytikaId id = AnalytikaId('save_task');\n",
    );
  }

  Future<void> test_aStaticMethodOfTheScreenIsNotAValue() {
    newFile(
      '$testPackageLibPath/tasks/add_task/widgets/save_button.dart',
      "import '../add_task_view.dart';\n\n"
          "final AnalytikaId id = AnalytikaId.parse('other');\n",
    );
    return assertInFile(
      file: 'tasks/add_task/add_task_view.dart',
      code: '''
final class AnalytikaId {
  const AnalytikaId(this.name);

  final String name;

  static AnalytikaId parse(String name) => AnalytikaId(name);
}

const AnalytikaId id = AnalytikaId('save_task');
''',
    );
  }

  Future<void> test_aNamedConstructorThroughAPrefixOfTheScreen() {
    newFile(
      '$testPackageLibPath/tasks/add_task/widgets/save_button.dart',
      "import '../add_task_view.dart' as view;\n\n"
          "final view.AnalytikaId id = view.AnalytikaId.named('other');\n",
    );
    return assertInFile(
      file: 'tasks/add_task/add_task_view.dart',
      code: '''
final class AnalytikaId {
  const AnalytikaId(this.name);
  const AnalytikaId.named(this.name);

  final String name;
}

const AnalytikaId id = AnalytikaId('save_task');
''',
      at: <String>["= ^AnalytikaId('save_task')^;"],
    );
  }
}

/// The rule in a package that lives in a folder named `widgets`, above its
/// `lib/`.
@reflectiveTest
final class LiteralFamilyInEnumUnderWidgetsTest extends AppRuleTest {
  @override
  String get testPackageRootPath => '$workspaceRootPath/widgets/app';

  @override
  void setUp() {
    rule = LiteralFamilyInEnum();
    super.setUp();
  }

  Future<void> test_aFileIsNotAWidgetOfAScreen() {
    newFile('$testPackageLibPath/other.dart', """
import 'tasks/tasks_provider.dart';

const AnalytikaId other = AnalytikaId('save_task2');
""");
    return assertInFile(
      file: 'tasks/tasks_provider.dart',
      code: '''
final class AnalytikaId {
  const AnalytikaId(this.name);

  final String name;
}

const AnalytikaId id = AnalytikaId('save_task');
''',
    );
  }
}
