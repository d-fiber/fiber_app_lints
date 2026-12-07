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

import 'package:fiber_app_lints/src/fixes/select/use_list_in_select.dart';
import 'package:fiber_app_lints/src/rules/select/select_mutable_object.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/provider/provider_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(SelectMutableObjectTest);
  });
}

@reflectiveTest
final class SelectMutableObjectTest extends ProviderRuleTest {
  @override
  void setUp() {
    rule = SelectMutableObject();
    super.setUp();
  }

  String select(String select) => stateSource('''
Widget f() => ProviderBuilder<ProviderServer>(
      select: $select,
      builder: (p) => const Text(''),
    );
''');

  Future<void> test_mutableObject() async {
    // Arrange
    final code = select('(p) => p.state.user');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'p.state.user',
        messageContainsAll: [
          "'p.state.user'",
          "'User.name' is not final",
          'never updates',
        ],
        correctionContains: '[p.state.user.name]',
      ),
    ]);
  }

  Future<void> test_nullableMutableObject() async {
    // Arrange
    final code = select('(p) => p.state.owner');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'p.state.owner',
        correctionContains: '[p.state.owner?.name]',
      ),
    ]);
  }

  Future<void> test_finalFieldsButHoldsAList() async {
    // Arrange
    final code = select('(p) => p.state.config');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'p.state.config',
        messageContainsAll: ["'Config.tags' is a List"],
      ),
    ]);
  }

  Future<void> test_wholeState() async {
    // Arrange
    final code = select('(p) => p.state');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'p.state',
        messageContainsAll: ['mutable object'],
      ),
    ]);
  }

  Future<void> test_notifierItself() async {
    // Arrange
    final code = select('(p) => p');

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf('(p) => p,') + 7, 1)]);
  }

  Future<void> test_listElement() async {
    // Arrange
    final code = select('(p) => [p.state.status, p.state.user]');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'p.state.user')]);
  }

  Future<void> test_listOfMutableObjects() async {
    // Arrange
    final code = select('(p) => p.state.users');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'p.state.users',
        messageContainsAll: ['elements'],
      ),
    ]);
  }

  Future<void> test_record() async {
    // Arrange
    final code = select('(p) => (p.state.status, p.state.name)');
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: '(p.state.status, p.state.name)',
        messageContainsAll: ['record', 'every notifyListeners()'],
        correctionContains:
            'Return a list instead: [p.state.status, p.state.name]',
      ),
    ]);

    // Act
    final fixed = await applyFix(UseListInSelect.new);

    // Assert
    expect(fixed, select('(p) => [p.state.status, p.state.name]'));
  }

  Future<void> test_namedRecord() async {
    // Arrange
    final code = select('(p) => (status: p.state.status, name: p.state.name)');
    await assertDiagnostics(code, [
      at(code: code, snippet: '(status: p.state.status, name: p.state.name)'),
    ]);

    // Act
    final fixed = await applyFix(UseListInSelect.new);

    // Assert
    expect(fixed, select('(p) => [p.state.status, p.state.name]'));
  }

  Future<void> test_recordInList() async {
    // Arrange
    final code = select('(p) => [p.state.status, (p.state.name, 1)]');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: '(p.state.name, 1)'),
    ]);
  }

  Future<void> test_recordTypedValue() async {
    // Arrange
    final code = select('(p) => p.state.pair');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'p.state.pair', messageContainsAll: ['record']),
    ]);
  }

  Future<void> test_blockBody() async {
    // Arrange
    final code = select('''(p) {
      if (p.state.name.isEmpty) return p.state.user;
      return null;
    }''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'p.state.user')]);
  }

  Future<void> test_childConstructor() async {
    // Arrange
    final code = stateSource('''
Widget f() => ProviderBuilder<ProviderServer>.child(
      select: (provider) => (provider.state.status, provider.isBusy),
      child: const Text(''),
      builder: (provider, child) => child,
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: '(provider.state.status, provider.isBusy)'),
    ]);
  }

  Future<void> test_providerPaint() async {
    // Arrange
    final code = stateSource('''
Widget f() => ProviderPaint<ProviderServer>(
      select: (provider) => provider.state.user,
      painter: (provider, canvas, size) {},
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'provider.state.user'),
    ]);
  }

  Future<void> test_immutableValues() async {
    // Arrange
    final code = select('''(p) => [
          p.state.status,
          p.state.name,
          p.state.logs,
          p.state.ports,
          p.state.origin,
          p.state.startedAt,
          p.state.uptime,
          p.state.user.name,
          p.state.logs.length,
          p.state.logs.where((l) => l.isNotEmpty),
          [for (final u in p.state.users) u.name],
          p.isBusy,
        ]''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_singleValues() async {
    // Arrange
    final code = stateSource('''
Widget f() => Column(children: [
      ProviderBuilder<ProviderServer>(
        select: (p) => p.state.status,
        builder: (p) => const Text(''),
      ),
      ProviderBuilder<ProviderServer>(
        select: (p) => p.state.logs,
        builder: (p) => const Text(''),
      ),
      ProviderBuilder<ProviderServer>(
        builder: (p) => Text(p.state.user.name),
      ),
    ]);
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_otherWidgets_notChecked() async {
    // Arrange
    final code = stateSource('''
class Other extends Widget {
  const Other({required Object? Function(ProviderServer) select});
}
Widget f() => Other(select: (p) => (p.state.status, p.state.user));
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_versionedValues_allowed_comparedByVersion() async {
    // Arrange
    final code = feedSource('''
Widget f() => Column(children: [
      ProviderBuilder<ProviderFeed>(
        select: (p) => p.state.user,
        builder: (p) => Text(p.state.user.value?.name ?? ''),
      ),
      ProviderBuilder<ProviderFeed>(
        select: (p) => p.state.cart,
        builder: (p) => Text('\${p.state.cart.items.length}'),
      ),
      ProviderBuilder<ProviderFeed>(
        select: (p) => [p.state.user, p.state.posts, p.state.count],
        builder: (p) => const Text(''),
      ),
    ]);
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_valueOfVersioned_isOrdinaryObject_stillChecked() async {
    // Arrange
    final code = feedSource('''
Widget f() => ProviderBuilder<ProviderFeed>(
      select: (p) => p.state.user.value,
      builder: (p) => const Text(''),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'p.state.user.value',
        messageContainsAll: ["'Profile.name' is not final"],
      ),
    ]);
  }

  Future<void> test_elementsOfCollectionLiterals() async {
    // Arrange
    final code = stateSource(r'''
Widget f() => Column(
      children: [
        ProviderBuilder<ProviderServer>(
          select: (p) => {p.state.name: p.state.user},
          builder: (p) => Text(p.state.user.name),
        ),
        ProviderBuilder<ProviderServer>(
          select: (p) => [if (p.isBusy) p.state.owner],
          builder: (p) => Text(p.state.name),
        ),
        ProviderBuilder<ProviderServer>(
          select: (p) => [...p.state.users],
          builder: (p) => Text(p.state.name),
        ),
        ProviderBuilder<ProviderServer>(
          select: (p) => [for (final user in p.state.users) user.name],
          builder: (p) => Text(p.state.name),
        ),
      ],
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'p.state.user'),
      at(code: code, snippet: 'p.state.owner'),
      at(code: code, snippet: 'p.state.users'),
    ]);
  }

  Future<void> test_mapEntry() async {
    // Arrange
    final code = stateSource(r'''
Widget f() => ProviderBuilder<ProviderServer>(
      select: (p) => MapEntry(p.state.name, p.state.user),
      builder: (p) => Text(p.state.user.name),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'MapEntry(p.state.name, p.state.user)'),
    ]);
  }
}
