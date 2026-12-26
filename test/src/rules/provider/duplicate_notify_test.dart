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

import 'package:fiber_app_lints/src/fixes/provider/remove_notify.dart';
import 'package:fiber_app_lints/src/rules/provider/duplicate_notify.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';
import '../../../support/editor_fix.dart';

void main() => defineReflectiveSuite(() => defineReflectiveTests(DuplicateNotifyTest));

@reflectiveTest
final class DuplicateNotifyTest extends AppRuleTest {
  static const String _file = 'cart/cart_provider.dart';

  @override
  void setUp() {
    rule = DuplicateNotify();
    super.setUp();
  }

  /// A provider whose class holds [body].
  String _provider(String body) =>
      '''
import 'package:fiber_app/mobile.dart';

final class Source {
  late final Stream<int> stream;
}

final class CartState {
  int count = 0;

  String title = '';

  List<int> lines = <int>[];

  String? note;
}

final class CartProvider extends ProviderNotifier<CartState> {
  final Source source = Source();

  CartProvider() : super(CartState());

$body
}
''';

  Future<void> _assert({required String body, List<String> at = const <String>[]}) =>
      assertInFile(file: _file, code: _provider(body), at: at);

  Future<void> test_twiceInARow() => _assert(
    body: '''
  void setLines(List<int> lines) {
    state.lines = lines;
    notifyListeners();
    notifyListeners();
  }
''',
    at: <String>['notifyListeners();\n    ^notifyListeners()^'],
  );

  Future<void> test_threeTimes() => _assert(
    body: '''
  void setCount(int count) {
    state.count = count;
    notifyListeners();
    notifyListeners();
    notifyListeners();
  }
''',
    at: <String>[
      'notifyListeners();\n    ^notifyListeners()^;\n    notifyListeners();\n  }',
      'notifyListeners();\n    notifyListeners();\n    ^notifyListeners()^;\n  }',
    ],
  );

  Future<void> test_withAReadInBetween() => _assert(
    body: '''
  void setCount(int count) {
    state.count = count;
    notifyListeners();
    final isEmpty = state.lines.isEmpty;
    print(isEmpty);
    notifyListeners();
  }
''',
    at: <String>['print(isEmpty);\n    ^notifyListeners()^'],
  );

  Future<void> test_afterAHelperThatNotifies() => _assert(
    body: '''
  void reset() {
    _setCount(0);
    notifyListeners();
  }

  void _setCount(int count) {
    state.count = count;
    notifyListeners();
  }
''',
    at: <String>['_setCount(0);\n    ^notifyListeners()^'],
  );

  Future<void> test_afterASetterThatNotifies() => _assert(
    body: '''
  set title(String value) {
    state.title = value;
    notifyListeners();
  }

  void rename() {
    title = 'Cart';
    notifyListeners();
  }
''',
    at: <String>["title = 'Cart';\n    ^notifyListeners()^"],
  );

  Future<void> test_onBothBranches() => _assert(
    body: '''
  void setCount(int count) {
    state.count = count;
    notifyListeners();
    if (count > 0) {
      notifyListeners();
    } else {
      notifyListeners();
    }
  }
''',
    at: <String>['if (count > 0) {\n      ^notifyListeners()^', '} else {\n      ^notifyListeners()^'],
  );

  Future<void> test_followedByALaterNotify() => _assert(
    body: '''
  void setBoth(int count) {
    state.count = count;
    notifyListeners();
    state.title = '\$count';
    notifyListeners();
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_followedByAHelperThatAlwaysNotifies() => _assert(
    body: '''
  void clear() {
    state.lines.clear();
    notifyListeners();
    _setCount(0);
  }

  void _setCount(int count) {
    state.count = count;
    notifyListeners();
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_conditionalNotifyBeforeAnother() => _assert(
    body: '''
  void setCount(int count) {
    if (count > 0) {
      state.count = count;
      notifyListeners();
    }
    state.title = '\$count';
    notifyListeners();
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_inAListener() => _assert(
    body: '''
  void follow() {
    source.stream.listen((count) {
      state.count = count;
      notifyListeners();
      notifyListeners();
    });
  }
''',
    at: <String>['notifyListeners();\n      ^notifyListeners()^'],
  );

  Future<void> test_anAwaitInBetween() => _assert(
    body: '''
  Future<void> load() async {
    state.count = 0;
    notifyListeners();
    await Future<void>.value();
    notifyListeners();
  }
''',
  );

  Future<void> test_aReturnInBetween() => _assert(
    body: '''
  void setCount(int count) {
    state.count = count;
    notifyListeners();
    if (count == 0) return;
    state.title = '\$count';
    notifyListeners();
  }
''',
  );

  Future<void> test_aCatchInBetween() => _assert(
    body: '''
  void parse(String text) {
    try {
      state.title = text;
      notifyListeners();
      state.count = int.parse(text);
      notifyListeners();
    } on FormatException {
      print(text);
    }
  }
''',
  );

  Future<void> test_oneNotifyPerBranch() => _assert(
    body: '''
  void setCount(int count) {
    if (count > 0) {
      state.count = count;
      notifyListeners();
    } else {
      state.count = 0;
      notifyListeners();
    }
  }
''',
  );

  Future<void> test_aHelperThatSometimesNotifies() => _assert(
    body: '''
  void setCount(int count) {
    state.count = count;
    notifyListeners();
    _clearIfEmpty();
  }

  void _clearIfEmpty() {
    if (state.lines.isEmpty) {
      state.title = '';
      notifyListeners();
    }
  }
''',
  );

  Future<void> test_aHelperThatAwaitsBeforeItsNotify() => _assert(
    body: '''
  void start() {
    state.count = 0;
    notifyListeners();
    _load();
  }

  Future<void> _load() async {
    await Future<void>.value();
    state.count = 1;
    notifyListeners();
  }
''',
  );

  Future<void> test_aLoopIsLeftToNotifyInLoop() => _assert(
    body: '''
  void fill(List<int> lines) {
    for (final line in lines) {
      state.lines.add(line);
      notifyListeners();
    }
  }
''',
  );

  Future<void> test_aSwitch() => _assert(
    body: '''
  void pick(int count) {
    state.count = count;
    switch (count) {
      case 0:
        notifyListeners();
      case 1:
        state.title = 'one';
        notifyListeners();
      default:
        notifyListeners();
    }
  }
''',
  );

  Future<void> test_aListenerAndAMethod() => _assert(
    body: '''
  void follow() {
    source.stream.listen((count) {
      state.count = count;
      notifyListeners();
    });
    state.title = 'following';
    notifyListeners();
  }
''',
  );

  Future<void> test_aTernary() => _assert(
    body: '''
  void toggle(bool isOn) {
    state.count = 1;
    notifyListeners();
    isOn ? notifyListeners() : print('off');
  }
''',
    at: <String>['isOn ? ^notifyListeners()^'],
  );

  Future<void> test_aShortCircuitThatMayChange() => _assert(
    body: '''
  void save(bool isOn) {
    state.count = 1;
    notifyListeners();
    final isSaved = isOn || _save();
    print(isSaved);
    notifyListeners();
  }

  bool _save() {
    state.title = 'saved';
    return true;
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_labeledLoops() => _assert(
    body: '''
  void walk() {
    state.count = 0;
    outer:
    for (var index = 0; index < 3; index++) {
      do {
        if (index == 1) continue outer;
        if (index == 2) break outer;
      } while (state.count < 0);
    }
    notifyListeners();
    notifyListeners();
  }
''',
    at: <String>['notifyListeners();\n    ^notifyListeners()^'],
  );

  Future<void> test_aSwitchExpressionAndCollections() => _assert(
    body: '''
  void pick(int count) {
    state.lines = <int>[if (count > 0) count else 0, for (final line in state.lines) line];
    state.title = switch (count) {
      0 => 'none',
      _ => 'some',
    };
    notifyListeners();
    notifyListeners();
  }
''',
    at: <String>['notifyListeners();\n    ^notifyListeners()^'],
  );

  Future<void> test_aThrowARethrowAndAFinally() => _assert(
    body: '''
  void check(int count) {
    try {
      if (count < 0) throw 'negative';
      state.count = count;
      notifyListeners();
    } catch (error) {
      rethrow;
    } finally {
      print('checked');
    }
    notifyListeners();
  }
''',
    at: <String>["print('checked');\n    }\n    ^notifyListeners()^"],
  );

  Future<void> test_cascadesAndANullAwareWrite() => _assert(
    body: '''
  void update(List<int> lines) {
    state
      ..lines = lines
      ..count = lines.length;
    notifyListeners();
    state.note ??= 'note';
    notifyListeners();
  }
''',
    at: <String>['notifyListeners()'],
  );

  Future<void> test_aLocalFunction() => _assert(
    body: '''
  void later() {
    void tick() {
      state.count++;
      notifyListeners();
      notifyListeners();
    }

    tick();
  }
''',
    at: <String>['notifyListeners();\n      ^notifyListeners()^'],
  );

  Future<void> test_aHelperThatAlwaysThrows() => _assert(
    body: '''
  void fail() {
    state.count = 1;
    notifyListeners();
    _fail();
    notifyListeners();
  }

  void _fail() => throw 'failed';
''',
  );

  Future<void> test_fixRemovesTheRepeatedNotify() async {
    // Arrange
    final code = _provider('''
  void setLines(List<int> lines) {
    state.lines = lines;
    notifyListeners();
    notifyListeners();
  }
''');
    await assertInFile(file: _file, code: code, at: <String>['notifyListeners();\n    ^notifyListeners()^']);

    // Act
    final files = await EditorFix(result).apply(factory: RemoveNotify.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      code.replaceFirst('    notifyListeners();\n    notifyListeners();\n', '    notifyListeners();\n'),
    );
  }

  Future<void> test_fixRemovesANotifyAHelperFollows() async {
    // Arrange
    final code = _provider('''
  void refresh() {
    state.count = 0;
    notifyListeners();
    _notify();
  }

  void _notify() => notifyListeners();
''');
    await assertInFile(file: _file, code: code, at: <String>['notifyListeners()']);

    // Act
    final files = await EditorFix(result).apply(factory: RemoveNotify.new, provider: resourceProvider);

    // Assert
    expect(
      files[result.path],
      code.replaceFirst('    state.count = 0;\n    notifyListeners();\n', '    state.count = 0;\n'),
    );
  }
}
