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

import 'package:fiber_app_lints/src/fixes/provider/move_to_init_state.dart';
import 'package:fiber_app_lints/src/rules/provider/load_in_constructor.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(LoadInConstructorTest);
  });
}

@reflectiveTest
final class LoadInConstructorTest extends AppRuleTest {
  static const String _file = 'tasks/tasks_provider.dart';

  @override
  void setUp() {
    rule = LoadInConstructor();
    super.setUp();
  }

  /// A provider whose members are [members], in a file that imports
  /// `dart:async`, the provider and the services.
  String _provider(String members) => source('''
import 'dart:async';

import 'package:fiber_app/fiber_app.dart';
import 'package:services/gen/services.g.dart';

final class TasksState {
  final bool isReachable;

  TasksState({this.isReachable = false});
}

final class TasksProvider extends ProviderNotifier<TasksState> {
$members}

void keep(BuildContext context) => unawaited(Services.network.refresh());
''');

  Future<void> test_anUnawaitedLoad() {
    final code = _provider('''
  TasksProvider() : super(TasksState()) {
    unawaited(Services.network.refresh());
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['^unawaited(Services.network.refresh())^;\n  }'],
    );
  }

  Future<void> test_aDiscardedLoadOnce() {
    final code = _provider('''
  TasksProvider() : super(TasksState()) {
    Services.network.refresh().then((_) => notifyListeners());
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>[
        '^Services.network.refresh().then((_) => notifyListeners())^',
      ],
    );
  }

  Future<void> test_aLoadGivenToTheState() {
    final code = _provider('''
  TasksProvider() : super(TasksState(isReachable: _start(Services.network.refresh())));

  static bool _start(Future<void> load) => true;
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['_start(^Services.network.refresh()^)'],
    );
  }

  Future<void> test_aLoadInAnInitializer() {
    final code = _provider('''
  final Future<void> _loading;

  TasksProvider() : _loading = Services.network.refresh(), super(TasksState());

  Future<void> get loading => _loading;
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['= ^Services.network.refresh()^, super'],
    );
  }

  Future<void> test_aLoadInAField() {
    final code = _provider('''
  final Future<void> loading = Services.network.refresh();

  TasksProvider() : super(TasksState());
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['= ^Services.network.refresh()^;\n\n  Tasks'],
    );
  }

  Future<void> test_aFutureCreated() {
    final code = _provider('''
  TasksProvider() : super(TasksState()) {
    unawaited(Future<void>.delayed(Duration.zero));
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['^unawaited(Future<void>.delayed(Duration.zero))^'],
    );
  }

  Future<void> test_aListenerRunsLater() => assertInFile(
    file: _file,
    code: _provider('''
  TasksProvider() : super(TasksState()) {
    Services.network.isReachable.stream.listen(
      (_) => unawaited(Services.network.refresh()),
    );
  }
'''),
  );

  Future<void> test_readsAndStreams() => assertInFile(
    file: _file,
    code: _provider('''
  final _network = Services.network;

  TasksProvider()
    : super(TasksState(isReachable: Services.network.isReachable.value)) {
    _network.isReachable.stream.listen(_onReachable);
  }

  void _onReachable(bool isReachable) => notifyListeners();
'''),
  );

  Future<void> test_aStaticField() => assertInFile(
    file: _file,
    code: _provider('''
  static final Future<void> warmUp = Services.network.refresh();

  TasksProvider() : super(TasksState());
'''),
  );

  Future<void> test_initState() => assertInFile(
    file: _file,
    code: _provider('''
  TasksProvider() : super(TasksState());

  @override
  void initState(BuildContext context) {
    unawaited(Services.network.refresh());
  }
'''),
  );

  Future<void> test_aClassThatIsNotAProvider() => assertInFile(
    file: 'tasks/tasks_loader.dart',
    code: source('''
import 'dart:async';

import 'package:services/gen/services.g.dart';

final class TasksLoader {
  TasksLoader(BuildContext context) {
    unawaited(Services.network.refresh());
  }
}
'''),
  );

  Future<void> test_aGeneratedFile() => assertInFile(
    file: 'tasks/tasks_provider.g.dart',
    code: _provider('''
  TasksProvider() : super(TasksState()) {
    unawaited(Services.network.refresh());
  }
'''),
  );

  Future<void> test_fixCreatesInitStateAndEndsTheConstructor() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  TasksProvider() : super(TasksState()) {
    unawaited(Services.network.refresh());
  }
'''),
      at: <String>['^unawaited(Services.network.refresh())^;\n  }'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MoveToInitState.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  TasksProvider() : super(TasksState());

  @override
  void initState(BuildContext context) {
    unawaited(Services.network.refresh());
  }
'''),
    );
  }

  Future<void> test_fixLeavesTheRestOfTheConstructor() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  TasksProvider() : super(TasksState()) {
    Services.network.isReachable.stream.listen(_onReachable);
    unawaited(Services.network.refresh());
  }

  void _onReachable(bool isReachable) => notifyListeners();
'''),
      at: <String>['^unawaited(Services.network.refresh())^;\n  }'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MoveToInitState.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  TasksProvider() : super(TasksState()) {
    Services.network.isReachable.stream.listen(_onReachable);
  }

  @override
  void initState(BuildContext context) {
    unawaited(Services.network.refresh());
  }

  void _onReachable(bool isReachable) => notifyListeners();
'''),
    );
  }

  Future<void> test_fixAddsToInitState() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  TasksProvider() : super(TasksState()) {
    unawaited(Services.network.refresh());
  }

  @override
  void initState(BuildContext context) {
    notifyListeners();
  }
'''),
      at: <String>['^unawaited(Services.network.refresh())^;\n  }'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MoveToInitState.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  TasksProvider() : super(TasksState());

  @override
  void initState(BuildContext context) {
    notifyListeners();
    unawaited(Services.network.refresh());
  }
'''),
    );
  }

  Future<void> test_noFixWhenInitStateIsAnArrow() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  TasksProvider() : super(TasksState()) {
    unawaited(Services.network.refresh());
  }

  @override
  void initState(BuildContext context) => notifyListeners();
'''),
      at: <String>['^unawaited(Services.network.refresh())^;\n  }'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MoveToInitState.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_noFixWhenTheLoadReadsAParameter() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  TasksProvider(Future<void> Function() load) : super(TasksState()) {
    unawaited(load());
  }
'''),
      at: <String>['^unawaited(load())^'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MoveToInitState.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_noFixInAnInitializer() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  final Future<void> loading = Services.network.refresh();

  TasksProvider() : super(TasksState());
'''),
      at: <String>['= ^Services.network.refresh()^;\n\n  Tasks'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MoveToInitState.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_aLateFieldLoadsWhenRead() => assertInFile(
    file: _file,
    code: _provider('''
  late final Future<void> loading = Services.network.refresh();

  TasksProvider() : super(TasksState());
'''),
  );

  Future<void> test_aCascadeOnce() {
    final code = _provider('''
  TasksProvider() : super(TasksState()) {
    Services.network.refresh()
      ..then((_) {})
      ..then((_) {});
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>[
        '^Services.network.refresh()\n      ..then((_) {})\n      ..then((_) {})^',
      ],
    );
  }

  Future<void> test_unawaitedOfAVariable() {
    final code = _provider('''
  TasksProvider() : super(TasksState()) {
    final Future<void> loading = Services.network.refresh();
    unawaited(loading);
  }
''');
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['= ^Services.network.refresh()^;\n    unawaited'],
    );
  }

  Future<void> test_noFixForALocalFunction() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  TasksProvider() : super(TasksState()) {
    Future<void> load() => Services.network.refresh();
    unawaited(load());
  }
'''),
      at: <String>['^unawaited(load())^'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MoveToInitState.new, provider: resourceProvider);

    // Assert
    expect(files, isEmpty);
  }

  Future<void> test_fixMovesTheCommentAbove() async {
    // Arrange
    await assertInFile(
      file: _file,
      code: _provider('''
  TasksProvider() : super(TasksState()) {
    // Checks the network.
    unawaited(Services.network.refresh());
  }
'''),
      at: <String>['^unawaited(Services.network.refresh())^'],
    );

    // Act
    final files = await EditorFix(result)
        .apply(factory: MoveToInitState.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      _provider('''
  TasksProvider() : super(TasksState());

  @override
  void initState(BuildContext context) {
    // Checks the network.
    unawaited(Services.network.refresh());
  }
'''),
    );
  }
}
