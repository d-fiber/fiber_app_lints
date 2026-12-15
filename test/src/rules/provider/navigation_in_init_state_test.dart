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

import 'package:fiber_app_lints/src/fixes/provider/move_to_ready.dart';
import 'package:fiber_app_lints/src/rules/provider/navigation_in_init_state.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NavigationInInitStateTest);
  });
}

@reflectiveTest
final class NavigationInInitStateTest extends AppRuleTest {
  static const String _file = 'tasks/tasks_provider.dart';

  @override
  void setUp() {
    rule = NavigationInInitState();
    super.setUp();
    newFile(
      '$testPackageLibPath/gen/app/routes.g.dart',
      source('''
final class AppNavigator {
  Future<void> settings() async {}
}

extension AppRouterContextExtension on BuildContext {
  AppNavigator get navigator => AppNavigator();
}
'''),
    );
  }

  /// A provider whose members are [members], in a file that imports
  /// `dart:async`, the provider and the generated routes.
  String _provider(String members) => source('''
import 'dart:async';

import 'package:fiber_app/fiber_app.dart';

import '../gen/app/routes.g.dart';

final class TasksState {}

final class TasksProvider extends ProviderNotifier<TasksState> {
  TasksProvider() : super(TasksState());

$members}

void keep() {
  unawaited(null);
  AppNavigator();
}
''');

  Future<void> test_aDialog() {
    final code = _provider('''
  @override
  void initState(BuildContext context) {
    unawaited(showDialog<void>(context: context, builder: (_) => const Text('Hi')));
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>["^showDialog<void>(context: context, builder: (_) => const Text('Hi'))^"],
    );
  }

  Future<void> test_aSheetInACondition() {
    final code = _provider('''
  @override
  void initState(BuildContext context) {
    if (context.hashCode > 0) {
      unawaited(showModalBottomSheet<void>(context: context, builder: (_) => const Text('Hi')));
    }
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>["^showModalBottomSheet<void>(context: context, builder: (_) => const Text('Hi'))^"],
    );
  }

  Future<void> test_theNavigatorOfFlutter() {
    final code = _provider('''
  @override
  void initState(BuildContext context) {
    Navigator.of(context).pop();
    Navigator.pop(context);
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['^Navigator.of(context).pop()^', '^Navigator.pop(context)^'],
    );
  }

  Future<void> test_theGeneratedNavigator() {
    final code = _provider('''
  @override
  void initState(BuildContext context) {
    unawaited(context.navigator.settings());
  }
''');
    return assertInFile(file: _file, code: code, at: <String>['^context.navigator.settings()^']);
  }

  Future<void> test_aSnackBar() {
    final code = _provider('''
  @override
  void initState(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hi')));
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>["^ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hi')))^"],
    );
  }

  Future<void> test_aClosureRunsLater() => assertInFile(
    file: _file,
    code: _provider('''
  @override
  void initState(BuildContext context) {
    _later(() => Navigator.pop(context));
  }

  void _later(void Function() run) => run();
'''),
  );

  Future<void> test_ready() => assertInFile(
    file: _file,
    code: _provider('''
  @override
  void ready(BuildContext context) {
    Navigator.pop(context);
    unawaited(context.navigator.settings());
  }
'''),
  );

  Future<void> test_anotherMethod() => assertInFile(
    file: _file,
    code: _provider('''
  void close(BuildContext context) => Navigator.pop(context);
'''),
  );

  Future<void> test_aClassThatIsNotAProvider() => assertInFile(
    file: 'tasks/tasks_helper.dart',
    code: source('''
final class TasksHelper {
  void initState(BuildContext context) => Navigator.pop(context);
}
'''),
  );

  Future<void> test_aGeneratedFile() => assertInFile(
    file: 'tasks/tasks_provider.g.dart',
    code: _provider('''
  @override
  void initState(BuildContext context) => Navigator.pop(context);
'''),
  );

  Future<void> test_fixCreatesReadyInPlaceOfInitState() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) {
    Navigator.pop(context);
  }
'''),
      at: <String>['^Navigator.pop(context)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  @override
  void ready(BuildContext context) {
    Navigator.pop(context);
  }
'''),
    );
  }

  Future<void> test_fixCreatesReadyAfterInitState() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) {
    notifyListeners();
    if (context.hashCode > 0) {
      Navigator.pop(context);
    }
  }
'''),
      at: <String>['^Navigator.pop(context)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  @override
  void initState(BuildContext context) {
    notifyListeners();
  }

  @override
  void ready(BuildContext context) {
    if (context.hashCode > 0) {
      Navigator.pop(context);
    }
  }
'''),
    );
  }

  Future<void> test_fixAddsToReady() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) {
    notifyListeners();
    Navigator.pop(context);
  }

  @override
  void ready(BuildContext context) {
    notifyListeners();
  }
'''),
      at: <String>['^Navigator.pop(context)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  @override
  void initState(BuildContext context) {
    notifyListeners();
  }

  @override
  void ready(BuildContext context) {
    notifyListeners();
    Navigator.pop(context);
  }
'''),
    );
  }

  Future<void> test_fixMovesAnArrowBody() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) => Navigator.pop(context);
'''),
      at: <String>['^Navigator.pop(context)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  @override
  void ready(BuildContext context) {
    Navigator.pop(context);
  }
'''),
    );
  }

  Future<void> test_noFixWhenReadyIsAnArrow() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) {
    Navigator.pop(context);
  }

  @override
  void ready(BuildContext context) => notifyListeners();
'''),
      at: <String>['^Navigator.pop(context)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_noFixWhenReadyNamesItsContextDifferently() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) {
    Navigator.pop(context);
  }

  @override
  void ready(BuildContext screen) {
    notifyListeners();
  }
'''),
      at: <String>['^Navigator.pop(context)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_noFixForAVariableTheRestReads() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) {
    final navigator = Navigator.of(context);
    navigator.pop();
  }
'''),
      at: <String>['^Navigator.of(context)^', '^navigator.pop()^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_afterTheFirstAwait() {
    final code = _provider('''
  @override
  Future<void> initState(BuildContext context) async {
    Navigator.of(context).pop();
    final int count = await Future<int>.value(1);
    if (count > 0) {
      Navigator.pop(context);
    }
  }
''');
    return assertInFile(file: _file, code: code, at: <String>['^Navigator.of(context).pop()^']);
  }

  Future<void> test_anAwaitInABranchStillRunsDuringTheBuild() {
    final code = _provider('''
  @override
  Future<void> initState(BuildContext context) async {
    if (context.hashCode > 0) {
      await Future<void>.value();
    }
    Navigator.pop(context);
  }
''');
    return assertInFile(file: _file, code: code, at: <String>['^Navigator.pop(context)^']);
  }

  Future<void> test_aHelperThatNavigates() {
    final code = _provider('''
  @override
  void initState(BuildContext context) {
    _open(context);
    _loop(context);
  }

  void _open(BuildContext context) => _close(context);

  void _close(BuildContext context) => Navigator.pop(context);

  void _loop(BuildContext context) => _loop(context);
''');
    return assertInFile(file: _file, code: code, at: <String>['^_open(context)^;\n    _loop']);
  }

  Future<void> test_aCascadeOnce() {
    final code = _provider('''
  @override
  void initState(BuildContext context) {
    Navigator.of(context)
      ..pop()
      ..pop();
  }
''');
    return assertInFile(file: _file, code: code, at: <String>['^Navigator.of(context)\n      ..pop()\n      ..pop()^']);
  }

  Future<void> test_aMixinOfAProvider() => assertInFile(
    file: _file,
    code: _provider('').replaceFirst('void keep()', '''
mixin Onboarding on ProviderNotifier<TasksState> {
  @override
  void initState(BuildContext context) {
    Navigator.pop(context);
  }
}

void keep()'''),
    at: <String>['^Navigator.pop(context)^'],
  );

  Future<void> test_fixMovesAnAwaitToAnAsyncReady() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  Future<void> initState(BuildContext context) async {
    await showDialog<void>(context: context, builder: (_) => const Text('Hi'));
  }
'''),
      at: <String>["^showDialog<void>(context: context, builder: (_) => const Text('Hi'))^"],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  @override
  Future<void> ready(BuildContext context) async {
    await showDialog<void>(context: context, builder: (_) => const Text('Hi'));
  }
'''),
    );
  }

  Future<void> test_noFixForAnAwaitIntoAReadyThatIsNotAsync() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  Future<void> initState(BuildContext context) async {
    await showDialog<void>(context: context, builder: (_) => const Text('Hi'));
  }

  @override
  void ready(BuildContext context) {
    notifyListeners();
  }
'''),
      at: <String>["^showDialog<void>(context: context, builder: (_) => const Text('Hi'))^"],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixMovesTheCommentsAbove() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) {
    notifyListeners(); // stays
    // Leaves the screen.
    Navigator.pop(context);
  }

  @override
  void ready(BuildContext context) {
    notifyListeners(); // first
  }
'''),
      at: <String>['^Navigator.pop(context)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  @override
  void initState(BuildContext context) {
    notifyListeners(); // stays
  }

  @override
  void ready(BuildContext context) {
    notifyListeners(); // first
    // Leaves the screen.
    Navigator.pop(context);
  }
'''),
    );
  }

  Future<void> test_noFixWhenReadyEndsWithReturn() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) {
    notifyListeners();
    Navigator.pop(context);
  }

  @override
  void ready(BuildContext context) {
    return;
  }
'''),
      at: <String>['^Navigator.pop(context)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixMovesIntoAnEmptyReadyAndRemovesInitState() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) {
    Navigator.pop(context);
  }

  @override
  void ready(BuildContext context) {}
'''),
      at: <String>['^Navigator.pop(context)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  @override
  void ready(BuildContext context) {
    Navigator.pop(context);
  }
'''),
    );
  }

  Future<void> test_fixAddsALoopAfterTheLastStatementOfAOneLineReady() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) {
    notifyListeners();
    for (final _ in <int>[1]) {
      Navigator.pop(context);
    }
  }

  @override
  void ready(BuildContext context) { notifyListeners(); }
'''),
      at: <String>['^Navigator.pop(context)^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  @override
  void initState(BuildContext context) {
    notifyListeners();
  }

  @override
  void ready(BuildContext context) { notifyListeners();
    for (final _ in <int>[1]) {
      Navigator.pop(context);
    } }
'''),
    );
  }

  Future<void> test_fixMovesAStatementWhoseClosureReturns() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) {
    // Greets the user once the screen shows.
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) {
          return const Text('Hi');
        },
      ),
    );
  }
'''),
      at: <String>[
        "^showDialog<void>(\n        context: context,\n        builder: (_) {\n          return const Text('Hi');\n        },\n      )^",
      ],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  @override
  void ready(BuildContext context) {
    // Greets the user once the screen shows.
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) {
          return const Text('Hi');
        },
      ),
    );
  }
'''),
    );
  }

  Future<void> test_fixIndentsAnArrowBodyWrittenOnTheNextLine() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) =>
      Navigator.of(
        context,
      ).pop();
'''),
      at: <String>['^Navigator.of(\n        context,\n      ).pop()^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  @override
  void ready(BuildContext context) {
    Navigator.of(
      context,
    ).pop();
  }
'''),
    );
  }

  Future<void> test_fixIndentsAnArrowBodyWrittenOnTheSameLine() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  @override
  void initState(BuildContext context) => Navigator.of(
    context,
  ).pop();
'''),
      at: <String>['^Navigator.of(\n    context,\n  ).pop()^'],
    );

    // Act
    final files = await EditorFix(result).apply(factory: MoveToReady.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  @override
  void ready(BuildContext context) {
    Navigator.of(
      context,
    ).pop();
  }
'''),
    );
  }
}
