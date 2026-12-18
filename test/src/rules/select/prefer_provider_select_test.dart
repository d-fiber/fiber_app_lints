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

import 'package:fiber_app_lints/src/fixes/select/add_select.dart';
import 'package:fiber_app_lints/src/rules/select/prefer_provider_select.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/provider/provider_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferProviderSelectTest);
  });
}

@reflectiveTest
final class PreferProviderSelectTest extends ProviderRuleTest {
  @override
  void setUp() {
    rule = PreferProviderSelect();
    super.setUp();
  }

  Future<void> test_singleField() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      builder: (p) => Text(p.state.title),
    );
''');
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'ProviderBuilder<ProviderCounter>',
        messageContainsAll: ['p.state.title'],
        correctionContains: "select: (p) => p.state.title'",
      ),
    ]);

    // Act
    final fixed = await applyFix(AddSelect.new);

    // Assert
    expect(
      fixed,
      source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => p.state.title,
      builder: (p) => Text(p.state.title),
    );
'''),
    );
  }

  Future<void> test_fixWritesNoTypeOnTheSelectParameter() async {
    // Arrange
    final code = source('''
Widget f() => ProviderBuilder<ProviderCounter>(
      builder: (ProviderCounter p) => Text(p.state.title),
    );
''');
    await assertDiagnostics(code, [at(code: code, snippet: 'ProviderBuilder<ProviderCounter>')]);

    // Act
    final fixed = await applyFix(AddSelect.new);

    // Assert
    expect(fixed, contains('select: (p) => p.state.title,'));
  }

  Future<void> test_childConstructor() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>.child(
      child: const Text('static'),
      builder: (provider, child) => Column(children: [Text(provider.state.title), child]),
    );
''');
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'ProviderBuilder<ProviderCounter>.child',
        correctionContains: "select: (provider) => provider.state.title'",
      ),
    ]);

    // Act
    final fixed = await applyFix(AddSelect.new);

    // Assert
    expect(
      fixed,
      source(r'''
Widget f() => ProviderBuilder<ProviderCounter>.child(
      child: const Text('static'),
      select: (provider) => provider.state.title,
      builder: (provider, child) => Column(children: [Text(provider.state.title), child]),
    );
'''),
    );
  }

  Future<void> test_providerPaint() async {
    // Arrange
    final code = stateSource(r'''
Widget f() => ProviderPaint<ProviderServer>(
      size: Size.zero,
      painter: (provider, canvas, size) {
        if (provider.state.status == Status.running) canvas.toString();
      },
    );
''');
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'ProviderPaint<ProviderServer>',
        messageContainsAll: ['ProviderPaint repaints', 'painter'],
        correctionContains: "select: (provider) => provider.state.status'",
      ),
    ]);

    // Act
    final fixed = await applyFix(AddSelect.new);

    // Assert
    expect(
      fixed,
      stateSource(r'''
Widget f() => ProviderPaint<ProviderServer>(
      size: Size.zero,
      select: (provider) => provider.state.status,
      painter: (provider, canvas, size) {
        if (provider.state.status == Status.running) canvas.toString();
      },
    );
'''),
    );
  }

  Future<void> test_mutableObject_noLintSinceSelectWouldNeverRebuild() async {
    // Arrange
    final code = stateSource(r'''
class UserTile extends Widget {
  const UserTile(User user);
}
Widget f() => ProviderBuilder<ProviderServer>(
      builder: (p) => UserTile(p.state.user),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_severalFields_list() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      builder: (vm) => Column(children: [
        Text(vm.state.title),
        Text('${vm.state.count}'),
        if (vm.isLoading) const Text('...'),
        Text(vm.state.title.toUpperCase()),
      ]),
    );
''');
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'ProviderBuilder<ProviderCounter>',
        messageContainsAll: ['[vm.state.title, vm.state.count, vm.isLoading]'],
      ),
    ]);

    // Act
    final fixed = await applyFix(AddSelect.new);

    // Assert
    expect(
      fixed,
      source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (vm) => [vm.state.title, vm.state.count, vm.isLoading],
      builder: (vm) => Column(children: [
        Text(vm.state.title),
        Text('${vm.state.count}'),
        if (vm.isLoading) const Text('...'),
        Text(vm.state.title.toUpperCase()),
      ]),
    );
'''),
    );
  }

  Future<void> test_parentPathCoversChild() async {
    // Arrange
    final code = source(r'''
class Info {
  const Info(this.count);
  final int count;
}
class ProviderInfo extends ChangeNotifier {
  Info state = const Info(0);
  bool isLoading = false;
}
Widget f() => ProviderBuilder<ProviderInfo>(
      builder: (p) => Text('${p.state} ${p.state.count}'),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'ProviderBuilder<ProviderInfo>', correctionContains: "select: (p) => p.state'"),
    ]);
  }

  Future<void> test_inferredTypeArgument_singleLine() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder(builder: (ProviderCounter p) => Text(p.label));
''');
    await assertDiagnostics(code, [at(code: code, snippet: 'ProviderBuilder', occurrence: 0)]);

    // Act
    final fixed = await applyFix(AddSelect.new);

    // Assert
    expect(
      fixed,
      source(r'''
Widget f() => ProviderBuilder(select: (p) => p.label, builder: (ProviderCounter p) => Text(p.label));
'''),
    );
  }

  Future<void> test_hasSelect() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => p.state.title,
      builder: (p) => Text(p.state.title),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_onlyCallbacksAndTearOffs() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      builder: (p) => ElevatedButton(
        onPressed: () => p.load(),
        child: TextField(onChanged: p.rename),
      ),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_notifierEscapes_noSafeSelect() async {
    // Arrange
    final code = source(r'''
Widget describe(ProviderCounter p) => Text(p.state.title);
Widget f() => ProviderBuilder<ProviderCounter>(
      builder: (p) => Column(children: [Text(p.state.title), describe(p)]),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_methodCallResult() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      builder: (p) => Text(p.format()),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_onlyStableValues() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      builder: (p) => Text(p.apiUrl),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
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
      builder: (p) => Text(p.profile?.name ?? ''),
    );
''');
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'ProviderBuilder<ProviderProfile>',
        correctionContains: "select: (p) => p.profile?.name'",
      ),
    ]);

    // Act
    final fixed = await applyFix(AddSelect.new);

    // Assert
    expect(
      fixed,
      code.replaceFirst(
        '      builder: (p) => Text(',
        '      select: (p) => p.profile?.name,\n'
            '      builder: (p) => Text(',
      ),
    );
  }

  Future<void> test_onlyMutableMemberRead_selectWouldFilterNothing() async {
    // Arrange
    final code = source(r'''
class ProviderSingleState extends ChangeNotifier {
  CounterState state = CounterState(0, '', []);
  final String apiUrl = '';
  int _hidden = 0;
  void bump() => _hidden++;
}
Widget f() => ProviderBuilder<ProviderSingleState>(
      builder: (p) => Text('${p.state} ${p.apiUrl}'),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_otherMutableMemberNotRead() async {
    // Arrange
    final code = source(r'''
class Info {
  const Info(this.count);
  final int count;
}
class ProviderTwoFields extends ChangeNotifier {
  Info state = const Info(0);
  bool isLoading = false;
}
Widget f() => ProviderBuilder<ProviderTwoFields>(
      builder: (p) => Text('${p.state}'),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'ProviderBuilder<ProviderTwoFields>', correctionContains: "select: (p) => p.state'"),
    ]);
  }

  Future<void> test_collection_comparedByContentSoSelected() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      builder: (p) => ListView.builder(
        itemCount: p.state.items.length,
        itemBuilder: (context, i) => Text(p.state.items[i]),
      ),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'ProviderBuilder<ProviderCounter>', correctionContains: "select: (p) => p.state.items'"),
    ]);
  }

  Future<void> test_listOfMutableObjects_noLintSinceRowsWouldFreeze() async {
    // Arrange
    final code = stateSource(r'''
Widget f() => ProviderBuilder<ProviderServer>(
      builder: (p) => ListView.builder(
        itemCount: p.state.users.length,
        itemBuilder: (context, i) => Text(p.state.users[i].name),
      ),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_streamBuilderInside_streamsAreListenedTo() async {
    // Arrange
    final code = source(r'''
class ProviderFeed extends ChangeNotifier {
  Stream<int> get counts => Stream.value(0);
  bool isLoading = false;
}
Widget f() => ProviderBuilder<ProviderFeed>(
      builder: (p) => StreamBuilder<int>(
        stream: p.counts,
        builder: (context, snap) => Text('${snap.data}'),
      ),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_assist_fromInsideBuilder() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      builder: (p) => Text(p.state.title),
    );
''');
    await assertDiagnostics(code, [at(code: code, snippet: 'ProviderBuilder<ProviderCounter>')]);

    // Act
    final fixed = await applyAssist(producer: AddSelect.new, snippet: 'Text(p.state');

    // Assert
    expect(
      fixed,
      source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => p.state.title,
      builder: (p) => Text(p.state.title),
    );
'''),
    );
  }

  Future<void> test_assist_offeredWhereRuleIsSilent_nothingElseChanges() async {
    // Arrange
    final code = source(r'''
class ProviderOneField extends ChangeNotifier {
  int count = 0;
}
Widget f() => ProviderBuilder<ProviderOneField>(
      builder: (p) => Text('${p.count}'),
    );
''');
    await assertNoDiagnostics(code);

    // Act
    final fixed = await applyAssist(producer: AddSelect.new, snippet: 'ProviderBuilder<');

    // Assert
    expect(
      fixed,
      source(r'''
class ProviderOneField extends ChangeNotifier {
  int count = 0;
}
Widget f() => ProviderBuilder<ProviderOneField>(
      select: (p) => p.count,
      builder: (p) => Text('${p.count}'),
    );
'''),
    );
  }

  Future<void> test_assist_notOffered_withSelectOrEscapeOrOutsideBuilder() async {
    // Arrange
    await assertNoDiagnostics(
      source(r'''
Widget describe(ProviderCounter p) => Text(p.state.title);
Widget f() => ProviderBuilder<ProviderCounter>(
      select: (p) => p.state.title,
      builder: (p) => Text(p.state.title),
    );
Widget g() => ProviderBuilder<ProviderCounter>(
      builder: (p) => describe(p),
    );
Widget h() => Text('');
'''),
    );

    // Act
    final withSelect = await applyAssist(producer: AddSelect.new, snippet: 'ProviderBuilder<');
    final withEscape = await applyAssist(producer: AddSelect.new, snippet: 'ProviderBuilder<', occurrence: 1);
    final outsideBuilder = await applyAssist(producer: AddSelect.new, snippet: "Text('')");

    // Assert
    expect(withSelect, isNull, reason: 'the builder already has a select');
    expect(withEscape, isNull, reason: 'the notifier escapes into describe');
    expect(outsideBuilder, isNull, reason: 'not inside a ProviderBuilder');
  }

  Future<void> test_versionedWhole() async {
    // Arrange
    final code = feedSource(r'''
Widget f() => ProviderBuilder<ProviderFeed>(
      builder: (p) => Text(p.state.user.describe()),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'ProviderBuilder<ProviderFeed>', correctionContains: "select: (p) => p.state.user'"),
    ]);
  }

  Future<void> test_versionedOnProvider_otherMembersMutable_selectFiltersTheirNotifications() async {
    // Arrange
    final code = feedSource('''
final class P extends ProviderNotifier<int> {
  P() : super(0);
  final Slot<String> name = Slot();
  bool isSaving = false;
}
Widget f() => ProviderBuilder<P>(
      builder: (p) => Text(p.name.describe()),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'ProviderBuilder<P>', correctionContains: "select: (p) => p.name'"),
    ]);
  }
}
