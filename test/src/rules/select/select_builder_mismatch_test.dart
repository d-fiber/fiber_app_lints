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

import 'package:fiber_app_lints/src/fixes/select/complete_select.dart';
import 'package:fiber_app_lints/src/rules/select/select_builder_mismatch.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/provider/provider_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(SelectBuilderMismatchTest);
  });
}

@reflectiveTest
final class SelectBuilderMismatchTest extends ProviderRuleTest {
  @override
  void setUp() {
    rule = SelectBuilderMismatch();
    super.setUp();
  }

  Future<void> test_fieldNotSelected() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => p.state.title,
      builder: (p) => Text('${p.state.title} ${p.state.count}'),
    );
''');
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'p.state.count',
        messageContainsAll: ["'p.state.count'"],
        correctionContains: 'select: (p) => [p.state.title, p.state.count]',
      ),
    ]);

    // Act
    final fixed = await applyFix(CompleteSelect.new);

    // Assert
    expect(
      fixed,
      source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => [p.state.title, p.state.count],
      builder: (p) => Text('${p.state.title} ${p.state.count}'),
    );
'''),
    );
  }

  Future<void> test_fixWritesNoTypeOnTheSelectParameter() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => p.state.title,
      builder: (ProviderCounter p) => Text('${p.state.title} ${p.state.count}'),
    );
''');
    await assertDiagnostics(code, [at(code: code, snippet: 'p.state.count')]);

    // Act
    final fixed = await applyFix(CompleteSelect.new);

    // Assert
    expect(fixed, contains('select: (p) => [p.state.title, p.state.count],'));
  }

  Future<void> test_childConstructor() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>.child(
      select: (provider) => provider.state.title,
      child: const Text('static'),
      builder: (provider, child) => Column(
        children: [Text('${provider.state.title} ${provider.state.count}'), child],
      ),
    );
''');
    await assertDiagnostics(code, [at(code: code, snippet: 'provider.state.count')]);

    // Act
    final fixed = await applyFix(CompleteSelect.new);

    // Assert
    expect(
      fixed,
      code.replaceFirst(
        'select: (provider) => provider.state.title,',
        'select: (provider) => [provider.state.title, provider.state.count],',
      ),
    );
  }

  Future<void> test_providerPaint() async {
    // Arrange
    final code = stateSource(r'''
Widget f() => ProviderPaint<ProviderServer>(
      select: (provider) => provider.state.status,
      painter: (provider, canvas, size) {
        if (provider.state.status == Status.running && provider.state.name.isNotEmpty) {
          canvas.toString();
        }
      },
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'provider.state.name.isNotEmpty',
        messageContainsAll: ['read by painter', 'ProviderPaint will not repaint'],
        correctionContains: 'select: (provider) => [provider.state.status, provider.state.name.isNotEmpty]',
      ),
    ]);
  }

  Future<void> test_finalListNotSelected_changedInPlace() async {
    // Arrange
    final code = stateSource(r'''
Widget f() => ProviderBuilder<ProviderServer>(
      select: (p) => p.state.status,
      builder: (p) => Text('${p.state.status} ${p.state.logs.length}'),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'p.state.logs.length',
        correctionContains: 'select: (p) => [p.state.status, p.state.logs.length]',
      ),
    ]);
  }

  Future<void> test_providerPaint_allSelected() async {
    // Arrange
    final code = stateSource(r'''
Widget f() => ProviderPaint<ProviderServer>(
      select: (provider) => [provider.state.status, provider.state.name.isNotEmpty],
      painter: (provider, canvas, size) {
        if (provider.state.status == Status.running && provider.state.name.isNotEmpty) {
          canvas.toString();
        }
      },
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_listSelect_missingOne() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => [p.state.title, p.state.count],
      builder: (p) => Column(children: [
        Text(p.state.title),
        Text('${p.state.count}'),
        if (p.isLoading) const Text('...'),
      ]),
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'p.isLoading')]);
  }

  Future<void> test_differentParameterNames() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (s) => s.state.count,
      builder: (b) => Text(b.state.title),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'b.state.title', correctionContains: 'select: (s) => [s.state.count, s.state.title]'),
    ]);
  }

  Future<void> test_outerProviderVariableInBuilder_sameNotifier() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => ProviderBuilder<ProviderCounter>(
        select: (p) => p.state.count,
        builder: (_) => Text(provider.state.title),
      ),
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'provider.state.title')]);
  }

  Future<void> test_nullAwareChain_fixKeepsOperator() async {
    // Arrange
    final code = source(r'''
class Profile {
  Profile(this.name);
  String name;
}
class ProviderProfile extends ChangeNotifier {
  Profile? profile;
  bool isLoading = false;
}
Widget f() => ProviderBuilder<ProviderProfile>(
      select: (p) => p.isLoading,
      builder: (p) => Text(p.isLoading ? '...' : p.profile?.name ?? ''),
    );
''');
    await assertDiagnostics(code, [at(code: code, snippet: 'p.profile?.name')]);

    // Act
    final fixed = await applyFix(CompleteSelect.new);

    // Assert
    expect(fixed, code.replaceFirst('select: (p) => p.isLoading,', 'select: (p) => [p.isLoading, p.profile?.name],'));
  }

  Future<void> test_listViewItemsNotSelected_onlyLengthSelected() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => p.state.items.length,
      builder: (p) => ListView.builder(
        itemCount: p.state.items.length,
        itemBuilder: (context, i) => Text(p.state.items[i]),
      ),
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'p.state.items', occurrence: 2)]);
  }

  Future<void> test_realisticList() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => [p.state.items, p.isLoading],
      builder: (p) => RefreshIndicator(
        onRefresh: p.load,
        child: ListView.builder(
          itemCount: p.isLoading ? 0 : p.state.items.length,
          itemBuilder: (context, i) => ElevatedButton(
            onPressed: () => p.rename(p.state.items[i] + p.state.title),
            child: Text(p.state.items[i]),
          ),
        ),
      ),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_allCovered() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => [p.state.title, p.state.count],
      builder: (p) => Text('${p.state.title} ${p.state.count}'),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_parentSelected() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => p.state,
      builder: (p) => Text('${p.state.title} ${p.state.items.length}'),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_callbacksAndTearOffs() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => p.state.title,
      builder: (p) => ElevatedButton(
        onPressed: () {
          if (!p.isLoading) p.increment();
        },
        child: TextField(onChanged: p.rename),
      ),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_stableValues_finalFieldsAndListenables() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => p.state.title,
      builder: (p) => Text('${p.state.title} ${p.apiUrl}'),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_opaqueSelect() async {
    // Arrange
    final code = source(r'''
Object? pick(ProviderCounter p) => p.state;
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => pick(p),
      builder: (p) => Text(p.state.title),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_noSelect() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      builder: (p) => Text(p.state.title),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_versionedNotSelected() async {
    // Arrange
    final code = feedSource(r'''
Widget f() => ProviderBuilder<ProviderFeed>(
      select: (p) => p.state.count,
      builder: (p) => Text(p.state.user.describe()),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'p.state.user', correctionContains: "'select: (p) => [p.state.count, p.state.user]'"),
    ]);
  }

  Future<void> test_versionedSelectedWhole_coversItsFields() async {
    // Arrange
    final code = feedSource(r'''
Widget f() => ProviderBuilder<ProviderFeed>(
      select: (p) => [p.state.user],
      builder: (p) =>
          Text(p.state.user.value?.name ?? '${p.state.user.isLoading}'),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_nullCheckKeepsTheChain() async {
    // Arrange
    final code = stateSource(r'''
Widget covered() => ProviderBuilder<ProviderServer>(
      select: (p) => p.state.owner?.name,
      builder: (p) => Text(p.state.owner!.name),
    );

Widget missed() => ProviderBuilder<ProviderServer>(
      select: (p) => p.state.name,
      builder: (p) => Text((p.state.owner)!.name),
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: '(p.state.owner)!.name')]);
  }

  Future<void> test_aMethodCalledOnTheNotifier() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => p.isLoading,
      builder: (p) => Text(p.isLoading ? '' : p.format()),
    );
''');
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'p.format()',
        messageContainsAll: ["'p.format()'"],
        correctionContains: 'select: (p) => [p.isLoading, p.format()]',
      ),
    ]);

    // Act
    final fixed = await applyFix(CompleteSelect.new);

    // Assert
    expect(fixed, code.replaceFirst('select: (p) => p.isLoading,', 'select: (p) => [p.isLoading, p.format()],'));
  }

  Future<void> test_aMethodOfTheAppOnAValueOfTheNotifier() async {
    // Arrange
    final code = source(r'''
extension Shout on String {
  String shout() => toUpperCase();
}

Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => p.isLoading,
      builder: (p) => Column(
        children: [Text(p.apiUrl.shout()), Text(p.apiUrl.toUpperCase())],
      ),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'p.apiUrl.shout()', correctionContains: 'select: (p) => [p.isLoading, p.apiUrl.shout()]'),
    ]);
  }

  Future<void> test_methodsThatAreCoveredOrCannotBeSelected() async {
    // Arrange
    final code = source(r'''
extension Lines on ProviderCounter {
  String lineAt(int index) => '$index';
}

Widget covered() => ProviderBuilder<ProviderCounter>(
      select: (p) => [p.isLoading, p.format()],
      builder: (p) => Text(p.isLoading ? '' : p.format()),
    );

Widget local() => ProviderBuilder<ProviderCounter>(
      select: (p) => p.isLoading,
      builder: (p) => Column(
        children: [
          for (var index = 0; index < 2; index++) Text(p.lineAt(index)),
          ElevatedButton(onPressed: () => p.format(), child: const Text('go')),
          ElevatedButton(onPressed: p.increment, child: const Text('add')),
        ],
      ),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_entryMethods_coveredByTheCountOrTheList() async {
    // Arrange
    final code = _shop(r'''
Widget byCount() => ProviderBuilder<ProviderShop>(
      select: (p) => p.state.count,
      builder: (p) => ListView.builder(
        itemCount: p.state.count,
        itemBuilder: (_, index) => Text('${p.state.labelAt(index)} ${p.state.priceAt(index)}'),
      ),
    );

Widget byList() => ProviderBuilder<ProviderShop>(
      select: (p) => p.state.labels,
      builder: (p) => ListView.builder(
        itemCount: p.state.labels.length,
        itemBuilder: (_, index) => Text(p.state.labelAt(index)),
      ),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_entryMethods_footerAtTheLastPosition() async {
    // Arrange
    final code = _shop(r'''
Widget f() => ProviderBuilder<ProviderShop>(
      select: (p) => [p.state.count, p.state.footer],
      builder: (p) => ListView.builder(
        itemCount: p.state.count + 1,
        itemBuilder: (_, index) {
          if (index == p.state.count) return Text(p.state.footer);
          return Text(p.state.labelAt(index));
        },
      ),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_entryMethods_notCovered_proposeTheCountNotTheState() async {
    // Arrange
    final code = _shop(r'''
Widget f() => ProviderBuilder<ProviderShop>(
      select: (p) => p.state.footer,
      builder: (p) => ListView.builder(
        itemCount: 3,
        itemBuilder: (_, index) => Text('${p.state.footer} ${p.state.labelAt(index)}'),
      ),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'p.state.labelAt(index)',
        messageContainsAll: ["'p.state.labelAt(index)'"],
        correctionContains: "'select: (p) => [p.state.footer, p.state.count]'",
      ),
    ]);
  }

  Future<void> test_entryMethods_selectedOneByOne_comparesTheWholeCall() async {
    // Arrange
    final code = _shop(r'''
Widget f(int index) => ProviderBuilder<ProviderShop>(
      select: (p) => [p.state.inCartAt(index)],
      builder: (p) => Text('${p.state.labelAt(index)} ${p.state.priceAt(index)} ${p.state.inCartAt(index)}'),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'p.state.labelAt(index)',
        correctionContains:
            "'select: (p) => [p.state.inCartAt(index), p.state.labelAt(index), p.state.priceAt(index)]'",
      ),
      at(code: code, snippet: 'p.state.priceAt(index)'),
    ]);
  }

  Future<void> test_entryMethods_selectedOneByOne_allCovered() async {
    // Arrange
    final code = _shop(r'''
Widget f(int index) => ProviderBuilder<ProviderShop>(
      select: (p) => [p.state.labelAt(index), p.state.priceAt(index)],
      builder: (p) => Text('${p.state.labelAt(index)} ${p.state.priceAt(index)}'),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_keyedMethod_coveredByItsMap_controllersNeedNoSelect() async {
    // Arrange
    final code = _shop(r'''
Widget f() => ProviderBuilder<ProviderShop>(
      select: (p) => [p.state.footer, p.state.errors],
      builder: (p) => Column(
        children: [
          Text(p.state.footer),
          TextField(controller: p.state.name),
          Text(p.state.errorOf(Field.name) ?? ''),
          Text(p.state.errorOf(Field.street) ?? ''),
        ],
      ),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_keyedMethod_notCovered_selectsTheCall() async {
    // Arrange
    final code = _shop(r'''
Widget f() => ProviderBuilder<ProviderShop>(
      select: (p) => p.state.footer,
      builder: (p) => Column(
        children: [
          TextField(controller: p.state.name),
          Text(p.state.errorOf(Field.name) ?? ''),
        ],
      ),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'p.state.errorOf(Field.name)',
        correctionContains: "'select: (p) => [p.state.footer, p.state.errorOf(Field.name)]'",
      ),
    ]);
  }

  /// [body] after a provider whose mutable state gives its entries by
  /// index (`labelAt`) and by key (`errorOf`).
  String _shop(String body) => source('''
enum Field { name, street }

final class ShopState {
  final TextEditingController name = TextEditingController();
  final Map<Field, String> errors = {};
  List<String> labels = [];
  List<int> prices = [];
  List<int> inCart = [];
  String footer = '';
  int get count => labels.length;
  String labelAt(int index) => labels[index];
  int priceAt(int index) => prices[index];
  int inCartAt(int index) => inCart[index];
  String? errorOf(Field field) => errors[field];
}

final class ProviderShop extends ProviderNotifier<ShopState> {
  ProviderShop() : super(ShopState());
}

$body''');
}
