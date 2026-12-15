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

import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:fiber_app_lints/src/analysis/view/widget_arrow_body.dart';
import 'package:fiber_app_lints/src/fixes/view/convert_to_block_body.dart';
import 'package:fiber_app_lints/src/rules/view/widget_builder_block_body.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(WidgetBuilderBlockBodyTest);
  });
}

@reflectiveTest
final class WidgetBuilderBlockBodyTest extends AppRuleTest {
  @override
  void setUp() {
    rule = WidgetBuilderBlockBody();
    super.setUp();
  }

  Future<void> test_buildWithAnArrow() => assertInFile(
    file: 'tasks/widgets/title.dart',
    code: source('''
final class Title extends StatelessWidget {
  const Title();

  Widget build(BuildContext context) => const Text('Tasks');
}
'''),
    at: <String>['context) ^=>^ const'],
  );

  Future<void> test_builderWithAnArrow() => assertInFile(
    file: 'tasks/widgets/title.dart',
    code: source('''
Widget wrap(Widget Function(BuildContext context) builder) =>
    builder(BuildContext());

final Object title = wrap((context) => const Text('Tasks'));
'''),
    at: <String>['builder) ^=>^\n', '(context) ^=>^ const'],
  );

  Future<void> test_buildInABlock() => assertInFile(
    file: 'tasks/widgets/title.dart',
    code: source('''
final class Title extends StatelessWidget {
  const Title();

  Widget build(BuildContext context) {
    return const Text('Tasks');
  }
}
'''),
  );

  Future<void> test_callsAndReads() => assertInFile(
    file: 'tasks/tasks_provider.dart',
    code: '''
final class TasksProvider {
  int count = 0;

  int get total => count;

  void add() => count++;

  void Function() get onAdd => () => add();
}
''',
  );

  Future<void> test_aWidgetOfAGenericType() => assertInFile(
    file: 'tasks/widgets/title.dart',
    code: source('''
T keep<T extends Widget>(T child) => child;
'''),
    at: <String>['child) ^=>^ child'],
  );

  Future<void> test_theFixKeepsComments() async {
    final code = source('''
final class Title extends StatelessWidget {
  const Title();

  Widget build(BuildContext context) => // The title of the screen.
      const Text('Tasks') /* shown once */;
}
''');
    final fixed = await _fixed(code);
    expect(fixed, contains('// The title of the screen.'));
    expect(fixed, contains('/* shown once */'));
    await assertInFile(file: 'tasks/widgets/title.dart', code: fixed);
  }

  Future<void> test_theFixOfNestedBuilders() async {
    final code = source('''
Widget wrap(Widget Function(BuildContext context) builder) {
  return builder(BuildContext());
}

final Object title = wrap((context) => wrap((inner) => const Text('Tasks')));
''');
    final once = await _fixed(code);
    final twice = await _fixed(once);
    expect(await _fixed(twice), twice);
    await assertInFile(file: 'tasks/widgets/title.dart', code: twice);
  }

  Future<void> test_theFixOfAnAsyncArrow() async {
    final code = source('''
Future<Widget> title() async => const Text('Tasks');
''');
    final fixed = await _fixed(code);
    expect(fixed, contains('async {'));
    await assertInFile(file: 'tasks/widgets/title.dart', code: fixed);
  }

  Future<void> test_theQuickFixWritesABlockWithReturn() async {
    // Arrange
    await assertInFile(
      file: 'tasks/widgets/title.dart',
      code: source('''
final class Title extends StatelessWidget {
  const Title();

  Widget build(BuildContext context) => const Text('Tasks');
}
'''),
      at: <String>['context) ^=>^ const'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: ConvertToBlockBody.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      source('''
final class Title extends StatelessWidget {
  const Title();

  Widget build(BuildContext context) {
return const Text('Tasks');
}
}
'''),
    );
  }

  /// [code] after the quick fix, applied to the first `=>` it fixes.
  Future<String> _fixed(String code) async {
    final path = '$testPackageLibPath/tasks/widgets/title.dart';
    newFile(path, code);
    final resolved = await resolveFile(path);
    final finder = _ArrowFinder();
    resolved.unit.accept(finder);
    final arrow = finder.arrow;
    if (arrow == null) return code;
    return code.replaceRange(arrow.offset, arrow.end, arrow.replacement(code));
  }
}

/// Finds the first `=>` that [WidgetArrowBody] rewrites.
final class _ArrowFinder extends RecursiveAstVisitor<void> {
  WidgetArrowBody? arrow;

  @override
  void visitExpressionFunctionBody(ExpressionFunctionBody node) {
    arrow ??= WidgetArrowBody.of(node);
    super.visitExpressionFunctionBody(node);
  }
}
