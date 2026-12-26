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

import 'package:fiber_app_lints/src/rules/provider/listener_feedback_loop.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() => defineReflectiveSuite(() => defineReflectiveTests(ListenerFeedbackLoopTest));

@reflectiveTest
final class ListenerFeedbackLoopTest extends AppRuleTest {
  static const String _file = 'marks/marks_provider.dart';

  @override
  void setUp() {
    rule = ListenerFeedbackLoop();
    super.setUp();
  }

  /// A provider whose class holds [body].
  String _provider(String body) =>
      '''
import 'package:fiber_app/mobile.dart';

final class Value<T> {
  Value(this.value);

  T value;

  late final Stream<T> stream;

  void refresh() {}
}

final class Field {
  String text = '';

  void addListener(void Function() listener) {}
}

final class MarksState {
  final Field draft = Field();

  int count = 0;
}

final class MarksProvider extends ProviderNotifier<MarksState> {
  final Value<int> _count = Value<int>(0);
  final Value<int> _total = Value<int>(0);
  late final Stream<int> numbers;

$body
}
''';

  Future<void> _assert({required String body, List<String> at = const <String>[]}) =>
      assertInFile(file: _file, code: _provider(body), at: at);

  Future<void> test_writesTheSourceInAClosure() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    _count.stream.listen((count) => _count.value = count + 1);
  }
''',
    at: <String>['_count.stream.listen((count) => _count.value = count + 1)'],
  );

  Future<void> test_refreshesTheSourceInAMethod() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    _count.stream.listen(_onCount);
  }

  void _onCount(int count) {
    state.count = count;
    _count.refresh();
  }
''',
    at: <String>['_count.stream.listen(_onCount)'],
  );

  Future<void> test_throughAHelper() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    _count.stream.listen(_onCount);
  }

  void _onCount(int count) => _store(count);

  void _store(int count) {
    _count.value = count;
  }
''',
    at: <String>['_count.stream.listen(_onCount)'],
  );

  Future<void> test_twoListenersThatWriteEachOther() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    _count.stream.listen((count) => _total.value = count * 2);
    _total.stream.listen((total) => _count.value = total ~/ 2);
  }
''',
    at: <String>['_count.stream.listen((count) => _total.value = count * 2)'],
  );

  Future<void> test_aListenerOfTheProviderThatNotifies() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    addListener(_onChange);
  }

  void _onChange() {
    state.count++;
    notifyListeners();
  }
''',
    at: <String>['addListener(_onChange)'],
  );

  Future<void> test_aControllerListenerThatWritesIt() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    state.draft.addListener(() => state.draft.text += '!');
  }
''',
    at: <String>["state.draft.addListener(() => state.draft.text += '!')"],
  );

  Future<void> test_aGuardedWrite() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    state.draft.addListener(_onDraft);
    _count.stream.listen(_onCount);
  }

  void _onDraft() {
    if (state.draft.text.length > 10) {
      state.draft.text = '';
    }
  }

  void _onCount(int count) {
    if (count < 10) return;
    _count.value = 0;
  }
''',
  );

  Future<void> test_writesTheStateAndNotifies() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    _count.stream.listen(_onCount);
    state.draft.addListener(_onDraft);
  }

  void _onCount(int count) {
    state.count = count;
    notifyListeners();
  }

  void _onDraft() {
    _total.value = state.draft.text.length;
    notifyListeners();
  }
''',
  );

  Future<void> test_aChainWithoutLoop() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    _count.stream.listen((count) => _total.value = count * 2);
    _total.stream.listen((total) => state.count = total);
  }
''',
  );

  Future<void> test_aListenerOfTheProviderThatOnlyWrites() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    addListener(() => _total.value = state.count);
  }
''',
  );

  Future<void> test_aConditionalNotify() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    addListener(_onChange);
  }

  void _onChange() {
    if (state.count > 10) {
      state.count = 10;
      notifyListeners();
    }
  }
''',
  );

  Future<void> test_listenToItself() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    listenTo<MarksProvider, int>(source: this, select: (provider) => provider.state.count, onChange: (_) => notifyListeners());
  }
''',
    at: <String>[
      'listenTo<MarksProvider, int>(source: this, select: (provider) => provider.state.count, onChange: (_) => notifyListeners())',
    ],
  );

  Future<void> test_writtenThroughThis() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    this._count.stream.listen(this._onCount);
  }

  void _onCount(int count) {
    this._count.value = count;
  }
''',
    at: <String>['this._count.stream.listen(this._onCount)'],
  );

  Future<void> test_writtenThroughASetter() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    _count.stream.listen((count) => total = count);
    _total.stream.listen((total) => (() => _count.value = total)());
  }

  set total(int value) => _total.value = value;
''',
    at: <String>['_count.stream.listen((count) => total = count)'],
  );

  Future<void> test_writesBehindEveryKindOfCondition() => _assert(
    body: '''
  MarksProvider() : super(MarksState()) {
    _count.stream.listen(_inALoop);
    _count.stream.listen(_inATry);
    _count.stream.listen((count) => count > 0 ? _count.value = 0 : null);
    _count.stream.listen((count) => count > 0 && _reset());
    _count.stream.listen(_afterAnExit);
    _count.stream.listen((count) => Future<void>.delayed(Duration.zero, () => _count.value = 0));
    numbers.listen((number) => _count.value = number);
  }

  void _inALoop(int count) {
    for (var index = 0; index < count; index++) {
      _count.value = index;
    }
  }

  void _inATry(int count) {
    try {
      _count.value = count;
    } catch (error) {
      print(error);
    }
  }

  bool _reset() {
    _count.value = 0;
    return true;
  }

  void _afterAnExit(int count) {
    for (final _ in <int>[count]) {
      break;
    }
    if (count > 5) {
      return;
    }
    _count.value = 0;
  }
''',
  );
}
