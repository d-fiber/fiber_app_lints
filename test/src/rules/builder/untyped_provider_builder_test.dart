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

import 'package:fiber_app_lints/src/rules/builder/untyped_provider_builder.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/provider/provider_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UntypedProviderBuilderTest);
  });
}

@reflectiveTest
final class UntypedProviderBuilderTest extends ProviderRuleTest {
  @override
  void setUp() {
    rule = UntypedProviderBuilder();
    super.setUp();
  }

  Future<void> test_missingTypeArgument() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder(builder: (p) => const Text('x'));
''');

    // Assert
    await assertDiagnostics(code, [at(code: code, snippet: 'ProviderBuilder')]);
  }

  Future<void> test_providerCreatingPlainChangeNotifier() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ChangeNotifier(),
      builder: (context, provider, child) => const Text('x'),
    );
''');

    // Assert
    await assertDiagnostics(code, [lint(code.indexOf('Provider('), 8)]);
  }

  Future<void> test_inferredOrGeneric() async {
    // Arrange
    final code = source(r'''
Widget f() => Provider(
      create: (_) => ProviderCounter(),
      builder: (context, provider, child) =>
          ProviderBuilder(builder: (ProviderCounter p) => Text(p.apiUrl)),
    );
Widget g<T extends ChangeNotifier>() =>
    ProviderBuilder<T>(builder: (p) => const Text('x'));
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_childConstructor() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder.child(
      child: const Text('x'),
      builder: (provider, child) => child,
    );
''');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'ProviderBuilder.child',
        messageContainsAll: ['ProviderBuilder'],
      ),
    ]);
  }

  Future<void> test_renderWidgets() async {
    // Arrange
    final code = source(r'''
Widget f() => Column(children: [
      ProviderPaint(painter: (provider, canvas, size) {}),
      ProviderOpacity(opacity: (provider) => 1),
    ]);
''');

    // Assert
    await assertDiagnostics(code, [
      at(
        code: code,
        snippet: 'ProviderPaint',
        messageContainsAll: ["'ProviderPaint'"],
      ),
      at(
        code: code,
        snippet: 'ProviderOpacity',
        messageContainsAll: ["'ProviderOpacity'"],
      ),
    ]);
  }

  Future<void> test_typedRenderWidgets() async {
    // Arrange
    final code = source(r'''
Widget f() => Column(children: [
      ProviderPaint<ProviderCounter>(painter: (provider, canvas, size) {}),
      ProviderOpacity<ProviderCounter>(opacity: (provider) => 1),
      ProviderBuilder<ProviderCounter>.child(
        child: const Text('x'),
        builder: (provider, child) => child,
      ),
    ]);
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_typed() async {
    // Arrange
    final code = source(r'''
Widget f() => ProviderBuilder<ProviderCounter>(
      builder: (p) => const Text('x'),
    );
''');

    // Assert
    await assertNoDiagnostics(code);
  }

  Future<void> test_untypedRead() async {
    // Arrange
    final code = stateSource('''
void f(BuildContext context) {
  context.read().notifyListeners();
  context.read<ProviderServer>().start();
  final ProviderServer server = context.read();
  server.start();
}
''');

    // Assert
    await assertDiagnostics(code, [
      at(code: code, snippet: 'read', messageContainsAll: ["'read'"]),
    ]);
  }
}
