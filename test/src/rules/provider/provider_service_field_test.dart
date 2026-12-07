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

import 'package:fiber_app_lints/src/rules/provider/provider_service_field.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ProviderServiceFieldTest);
  });
}

/// The imports and the state of the tested providers.
const String _state = '''
import 'package:fiber_app/fiber_app.dart';
import 'package:services/gen/services.g.dart';

final class NetworkState {
  NetworkState({required this.isReachable});

  bool isReachable;
}

''';

@reflectiveTest
final class ProviderServiceFieldTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ProviderServiceField();
    super.setUp();
  }

  Future<void> test_fieldAndSuper() => assertInFile(
    file: 'network_provider.dart',
    code:
        '''
${_state}final class NetworkProvider extends ProviderNotifier<NetworkState> {
  NetworkProvider()
    : super(NetworkState(isReachable: Services.network.isReachable.value)) {
    _network.isReachable.stream.listen(_onReachable);
  }

  final _network = Services.network;

  Future<void> refresh() => _network.refresh();

  void _onReachable(bool isReachable) {}
}
''',
  );

  Future<void> test_readInAMethod() => assertInFile(
    file: 'network_provider.dart',
    code:
        '''
${_state}final class NetworkProvider extends ProviderNotifier<NetworkState> {
  NetworkProvider() : super(NetworkState(isReachable: true));

  Future<void> refresh() => Services.network.refresh();
}
''',
    at: <String>['Services.network.refresh()'],
  );

  Future<void> test_readInTheConstructorBody() => assertInFile(
    file: 'network_provider.dart',
    code:
        '''
${_state}final class NetworkProvider extends ProviderNotifier<NetworkState> {
  NetworkProvider() : super(NetworkState(isReachable: true)) {
    Services.network.isReachable.stream.listen(_onReachable);
  }

  void _onReachable(bool isReachable) {}
}
''',
    at: <String>['Services.network.isReachable.stream.listen(_onReachable)'],
  );

  Future<void> test_publicField() => assertInFile(
    file: 'network_provider.dart',
    code:
        '''
${_state}final class NetworkProvider extends ProviderNotifier<NetworkState> {
  NetworkProvider() : super(NetworkState(isReachable: true));

  final network = Services.network;
}
''',
    at: <String>['final ^network'],
  );

  Future<void> test_fieldBelowAMethod() => assertInFile(
    file: 'network_provider.dart',
    code:
        '''
${_state}final class NetworkProvider extends ProviderNotifier<NetworkState> {
  NetworkProvider() : super(NetworkState(isReachable: true));

  Future<void> refresh() => _network.refresh();

  final _network = Services.network;
}
''',
    at: <String>['final ^_network'],
  );

  Future<void> test_fieldThatKeepsAValue() => assertInFile(
    file: 'network_provider.dart',
    code:
        '''
${_state}final class NetworkProvider extends ProviderNotifier<NetworkState> {
  final _isReachable = Services.network.isReachable.value;

  NetworkProvider() : super(NetworkState(isReachable: true));

  bool get isReachable => _isReachable;
}
''',
    at: <String>['Services.network.isReachable.value'],
  );

  Future<void> test_prefixedImport() => assertInFile(
    file: 'network_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';
import 'package:services/gen/services.g.dart' as gen;

final class NetworkState {
  NetworkState({required this.isReachable});

  bool isReachable;
}

final class NetworkProvider extends ProviderNotifier<NetworkState> {
  final _network = gen.Services.network;

  NetworkProvider()
    : super(NetworkState(isReachable: gen.Services.network.isReachable.value));

  Future<void> refresh() => _network.refresh();

  Future<void> retry() => gen.Services.network.refresh();
}
''',
    at: <String>['gen.Services.network.refresh()'],
  );

  Future<void> test_readInAnExtensionOfTheProvider() => assertInFile(
    file: 'network_provider.dart',
    code:
        '''
${_state}final class NetworkProvider extends ProviderNotifier<NetworkState> {
  NetworkProvider() : super(NetworkState(isReachable: true));
}

extension on NetworkProvider {
  Future<void> refresh() => Services.network.refresh();
}
''',
    at: <String>['Services.network.refresh()'],
  );

  Future<void> test_givenToARedirectingConstructor() => assertInFile(
    file: 'network_provider.dart',
    code:
        '''
${_state}final class NetworkProvider extends ProviderNotifier<NetworkState> {
  final _network = Services.network;

  NetworkProvider() : this._(Services.network.isReachable.value);

  NetworkProvider._(bool isReachable)
    : super(NetworkState(isReachable: isReachable));

  Future<void> refresh() => _network.refresh();
}
''',
  );
}
