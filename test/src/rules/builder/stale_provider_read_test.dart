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

import 'package:fiber_app_lints/src/rules/builder/stale_provider_read.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/provider/provider_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(StaleProviderReadTest);
  });
}

@reflectiveTest
final class StaleProviderReadTest extends ProviderRuleTest {
  @override
  void setUp() {
    rule = StaleProviderRead();
    super.setUp();
  }

  Future<void> test_stateFieldInText() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => Text(provider.state.title),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'provider.state.title', messageContainsAll: ["'provider.state.title'"]),
    ]);
  }

  Future<void> test_correctionGivesAFixAndNoIgnore() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => Text(provider.state.title),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'provider.state.title',
        correctionContains: RegExp(
          r'^Read it in the builder of a ProviderBuilder whose select returns it, or, for a '
          r'value read once, keep it in a final field of the provider\.$',
        ),
      ),
    ]);
  }

  Future<void> test_localVariable() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) {
        final state = provider.state;
        return Text(state.title);
      },
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'provider.state')]);
  }

  Future<void> test_condition() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) =>
          provider.isLoading ? const Text('...') : const Text('ok'),
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'provider.isLoading')]);
  }

  Future<void> test_explicitGetter() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => Text(provider.label),
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'provider.label')]);
  }

  Future<void> test_methodResultDisplayed() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => Text(provider.format()),
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'provider.format()')]);
  }

  Future<void> test_widgetBuildingClosure_itemBuilderRunsAtBuild() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => ListView.builder(
        itemCount: provider.state.items.length,
        itemBuilder: (context, i) => Text(provider.state.items[i]),
      ),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'provider.state.items.length'),
      at(code: code, snippet: 'provider.state.items', occurrence: 1),
    ]);
  }

  Future<void> test_providerValue() async {
    // Arrange
    final code = source(r'''
Widget f(ProviderCounter vm) => Provider.value(
      value: vm,
      builder: (context, provider, child) => Text(provider.state.title),
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'provider.state.title')]);
  }

  Future<void> test_insideProviderBuilder() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => Column(children: [
        ProviderBuilder<ProviderCounter>(
          builder: (p) => Text(p.state.title),
        ),
        ProviderBuilder<ProviderCounter>(
          builder: (_) => Text(provider.state.title),
        ),
      ]),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_childConstructor_builderIsReactive() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => ProviderBuilder<ProviderCounter>.child(
        select: (provider) => provider.state.title,
        child: const Text('static'),
        builder: (provider, child) => Column(children: [Text(provider.state.title), child]),
      ),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_childConstructor_childIsBuiltOnce() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => ProviderBuilder<ProviderCounter>.child(
        child: Text(provider.state.title),
        builder: (provider, child) => child,
      ),
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'provider.state.title')]);
  }

  Future<void> test_renderWidgets_callbacksAreReactive() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => Column(children: [
        ProviderOpacity<ProviderCounter>(
          opacity: (provider) => provider.isLoading ? 0.5 : 1,
          child: const Text('x'),
        ),
        ProviderPaint<ProviderCounter>(
          painter: (provider, canvas, size) => provider.state.count.toString(),
        ),
      ]),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_providerValue_reported() async {
    // Arrange
    final code = source(r'''
Widget f(ProviderCounter existing) => Provider.value(
      value: existing,
      builder: (context, provider, child) => Text(provider.state.title),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'provider.state.title', messageContainsAll: ['Provider.builder']),
    ]);
  }

  Future<void> test_providerMulti2() async {
    // Arrange
    final code = stateSource(r'''
Widget f() => ProviderMulti2(
      create1: ProviderServer.new,
      create2: () => ValueNotifier(0),
      builder: (context, provider1, provider2) => Column(children: [
        Text(provider1.state.name),
        Text('${provider2.value}'),
        Text(provider1.host),
        ProviderBuilder<ProviderServer>(
          select: (p) => p.state.status,
          builder: (p) => Text('${p.state.status} ${provider2.value}'),
        ),
        ElevatedButton(onPressed: provider1.start, child: const Text('Start')),
      ]),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'provider1.state.name',
        messageContainsAll: ["'provider1.state.name'", 'ProviderMulti2.builder'],
      ),
      at(code: code, snippet: 'provider2.value'),
    ]);
  }

  Future<void> test_providerMulti6() async {
    // Arrange
    final code = stateSource(r'''
class A extends ChangeNotifier { int a = 0; }
class B extends ChangeNotifier { int b = 0; }
class C extends ChangeNotifier { int c = 0; }
class D extends ChangeNotifier { int d = 0; }
class E extends ChangeNotifier { int e = 0; }
Widget f() => ProviderMulti6(
      create1: A.new,
      create2: B.new,
      create3: C.new,
      create4: D.new,
      create5: E.new,
      create6: ProviderServer.new,
      builder: (context, provider1, provider2, provider3, provider4, provider5, provider6) =>
          Text('${provider1.a} ${provider6.state.status}'),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'provider1.a'),
      at(code: code, snippet: 'provider6.state.status'),
    ]);
  }

  Future<void> test_methodTearOff() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => ElevatedButton(
        onPressed: provider.increment,
        child: const Text('+'),
      ),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_callbacks() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => Column(children: [
        ElevatedButton(
          onPressed: () => provider.load(),
          child: const Text('load'),
        ),
        ElevatedButton(
          onPressed: () {
            if (provider.state.count > 3) provider.increment();
          },
          child: const Text('+'),
        ),
        TextField(onChanged: (v) => provider.rename(provider.state.title + v)),
        TextField(onChanged: provider.rename),
      ]),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_stableValues_finalFieldsAndListenables() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => Column(children: [
        Text(provider.apiUrl),
        TextField(controller: provider.ticks),
      ]),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_voidCallAtBuildTime() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) {
        provider.load();
        return const Text('x');
      },
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_nullAwareChain() async {
    // Arrange
    final code = source(r'''
class Profile {
  Profile(this.name);
  String name;
}
class ProviderProfile extends ChangeNotifier {
  Profile? profile;
}
Widget f() => Provider(
      create: (_) => ProviderProfile(),
      builder: (context, provider, child) => Text(provider.profile?.name ?? ''),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'provider.profile?.name', messageContainsAll: ["'provider.profile?.name'"]),
    ]);
  }

  Future<void> test_initialArguments_readOnceByDesign() async {
    // Arrange
    final code = source(r'''
Widget f(Stream<int> counts) => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => Column(children: [
        StreamBuilder<int>(
          stream: counts,
          initialData: provider.state.count,
          builder: (context, snap) => Text('${snap.data}'),
        ),
        TextFormField(initialValue: provider.state.title),
      ]),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_streamAndListenableResults_listenedNotDisplayed() async {
    // Arrange
    final code = source(r'''
class ProviderFeed extends ChangeNotifier {
  Stream<int> watch() => Stream.value(0);
  Future<int> fetch() async => 0;
  TextEditingController controllerFor(String id) => TextEditingController();
}
Widget f() => Provider(
      create: (_) => ProviderFeed(),
      builder: (context, provider, child) => Column(children: [
        StreamBuilder<int>(
          stream: provider.watch(),
          builder: (context, snap) => Text('${snap.data}'),
        ),
        FutureBuilder<int>(
          future: provider.fetch(),
          builder: (context, snap) => Text('${snap.data}'),
        ),
        TextField(controller: provider.controllerFor('a')),
      ]),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_keys() async {
    // Arrange
    final code = source(r'''
class ProviderForm extends ChangeNotifier {
  GlobalKey<Object> formKey = GlobalKey();
}
Widget f() => Provider(
      create: (_) => ProviderForm(),
      builder: (context, provider, child) =>
          Form(key: provider.formKey, child: const Text('x')),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_deferredWidgetBuilders_builtWhenOpened() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => Column(children: [
        PopupMenuButton<String>(
          itemBuilder: (_) => [
            for (final item in provider.state.items)
              PopupMenuItem(child: Text(item)),
          ],
        ),
        ElevatedButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => Text(provider.state.title)),
          ),
          child: const Text('details'),
        ),
        ElevatedButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => Text(provider.label),
          ),
          child: const Text('dialog'),
        ),
      ]),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_streamBuilderSkipped_builderScanned() async {
    // Arrange
    final code = source(r'''
Widget f(Stream<int> counts) => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => StreamBuilder<int>(
        stream: counts,
        builder: (context, snap) => Text(provider.state.title),
      ),
    );
Widget g() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => Builder(
        builder: (context) => Text(provider.state.title),
      ),
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'provider.state.title', occurrence: 1)]);
  }

  Future<void> test_versionedReadWhole_changesInPlace() async {
    // Arrange
    final code = feedSource(r'''
Widget f() => Provider(
      create: (_) => ProviderFeed(),
      builder: (context, provider, child) => Text(provider.state.user.describe()),
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'provider.state.user')]);
  }

  Future<void> test_closureOfACollectionMethod() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) => Column(
        children: provider.state.items
            .where((item) => item != provider.state.title)
            .map((item) => Text(item))
            .toList(),
      ),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'provider.state.items'),
      at(code: code, snippet: 'provider.state.title'),
    ]);
  }

  Future<void> test_localAliasOfTheNotifier() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) {
        final counter = provider;
        return Text(counter.state.title);
      },
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'counter.state.title')]);
  }

  Future<void> test_finalListChangedInPlace() async {
    // Arrange
    final code = stateSource(r'''
Widget f() => Provider(
      create: (_) => ProviderServer(),
      builder: (context, provider, child) => Column(
        children: [
          for (final line in provider.state.logs) Text(line),
          Text('${provider.state.origin.x}'),
        ],
      ),
    );
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'provider.state.logs')]);
  }

  Future<void> test_getterComputedFromFinalFields() async {
    // Arrange
    final code = source(r'''
final class ReceiptState {
  final int amountCents;
  final List<int> lines = [];
  int tip = 0;
  ReceiptState(this.amountCents);
  String get label => _money(amountCents);
  String _money(int cents) => '${cents / 100}';
}

extension ReceiptStateLabels on ReceiptState {
  String get amount => 'Total ${this.amountCents} $label';
  String get withTip => '${amountCents + tip}';
  String get lineCount => '${lines.length}';
}

final class ProviderReceipt extends ProviderNotifier<ReceiptState> {
  ProviderReceipt() : super(ReceiptState(100));
}

Widget f() => Provider(
      create: (_) => ProviderReceipt(),
      builder: (context, provider, child) => Column(
        children: [
          Text(provider.state.amount),
          Text(provider.state.label),
          Text(provider.state.withTip),
          Text(provider.state.lineCount),
        ],
      ),
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'provider.state.withTip'),
      at(code: code, snippet: 'provider.state.lineCount'),
    ]);
  }
}
