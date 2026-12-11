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

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:fiber_app_lints/src/rules/builder/stale_provider_read.dart';
import 'package:fiber_app_lints/src/rules/builder/untyped_provider_builder.dart';
import 'package:fiber_app_lints/src/rules/notifier/unguarded_notify.dart';
import 'package:fiber_app_lints/src/rules/notifier/unremoved_listener.dart';
import 'package:fiber_app_lints/src/rules/notifier/unstored_subscription.dart';
import 'package:fiber_app_lints/src/rules/select/prefer_provider_select.dart';
import 'package:fiber_app_lints/src/rules/select/select_builder_mismatch.dart';
import 'package:fiber_app_lints/src/rules/select/select_mutable_object.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/provider/provider_rule_test_base.dart';

/// A realistic, correctly written screen in the current style of
/// `provider`: a `ProviderNotifier` with a mutable state
/// (`state.x = ...; notifyListeners();`) fed by a stored subscription,
/// `ProviderMulti2` built once, `ProviderBuilder` with list selects,
/// `ProviderBuilder.child`, `ProviderPaint` and `ProviderOpacity`, and async
/// loads written in the plain style (`isSearching` / `error` fields, an
/// async method that returns when the notifier is disposed).
/// No rule may report anything on it.
const notifierScreen = r'''
class ProviderClock extends ProviderNotifier<Duration> {
  ProviderClock() : super(Duration.zero);
}

class ProviderLiveServer extends ProviderNotifier<ServerState> {
  ProviderLiveServer(Stream<String> logs) : super(ServerState()) {
    logs.listen((line) {
      state.logs.add(line);
      notifyListeners();
    }).store(this);
  }

  final String host = 'localhost';
  final TextEditingController controller = TextEditingController();

  void rename(String name) {
    if (state.name == name) return;
    state.name = name;
    notifyListeners();
  }
}

final class ProfileState {
  String? profile;
  List<String> results = [];
}

class ProviderProfile extends ProviderNotifier<ProfileState> {
  ProviderProfile() : super(ProfileState());

  bool isSearching = false;
  Object? error;

  Future<List<String>> fetch(String query) async => [query];
  Future<String> fetchProfile() async => 'me';

  Future<void> search(String query) async {
    isSearching = true;
    notifyListeners();
    try {
      final results = await fetch(query);
      if (isDisposed) return;
      state.results = results;
      error = null;
    } on Exception catch (e) {
      if (isDisposed) return;
      error = e;
    }
    isSearching = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    final profile = await fetchProfile();
    if (isDisposed) return;
    state.profile = profile;
    notifyListeners();
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => Provider(
        create: (_) => ProviderProfile(),
        builder: (context, provider, child) => Column(children: [
          TextField(onChanged: provider.search),
          ElevatedButton(
            onPressed: provider.refresh,
            child: const Text('Refresh'),
          ),
          ProviderBuilder<ProviderProfile>(
            select: (provider) => [provider.isSearching, provider.error, provider.state.profile],
            builder: (provider) => provider.isSearching
                ? const Text('...')
                : Text(provider.error == null ? provider.state.profile ?? '' : '${provider.error}'),
          ),
          ProviderBuilder<ProviderProfile>(
            select: (provider) => provider.state.results,
            builder: (provider) => Text('${provider.state.results.length}'),
          ),
        ]),
      );
}

class ServerScreen extends StatelessWidget {
  const ServerScreen({super.key, required this.logs});

  final Stream<String> logs;

  @override
  Widget build(BuildContext context) => ProviderMulti2(
        create1: () => ProviderLiveServer(logs),
        create2: ProviderClock.new,
        builder: (context, provider1, provider2) => Column(children: [
          ProviderBuilder<ProviderLiveServer>(
            select: (provider) => provider.state.status,
            builder: (provider) => Text(provider.state.status.name),
          ),
          ProviderBuilder<ProviderLiveServer>(
            select: (provider) => [provider.state.name, provider.state.user.name, provider.state.owner?.name],
            builder: (provider) => Text(
              '${provider.state.name} ${provider.state.user.name} ${provider.state.owner?.name}',
            ),
          ),
          ProviderBuilder<ProviderLiveServer>(
            select: (provider) => provider.state.logs,
            builder: (provider) => ListView.builder(
              itemCount: provider.state.logs.length,
              itemBuilder: (context, i) => Text(provider.state.logs[i]),
            ),
          ),
          ProviderBuilder<ProviderLiveServer>(
            select: (provider) => [for (final u in provider.state.users) u.name],
            builder: (provider) => Text('${[for (final u in provider.state.users) u.name]}'),
          ),
          ProviderBuilder<ProviderLiveServer>.child(
            select: (provider) => provider.state.status == Status.running,
            child: const Text('expensive'),
            builder: (provider, child) => Column(children: [
              if (provider.state.status == Status.running) child,
            ]),
          ),
          ProviderOpacity<ProviderClock>(
            opacity: (provider) => provider.state == Duration.zero ? 0.5 : 1,
            child: const Text('clock'),
          ),
          ProviderPaint<ProviderLiveServer>(
            select: (provider) => provider.state.logs.length,
            painter: (provider, canvas, size) => canvas.toString(),
          ),
          Text(provider1.host),
          TextField(controller: provider1.controller, onChanged: provider1.rename),
          TextFormField(
            initialValue: provider1.state.name,
            onChanged: provider1.rename,
          ),
          ElevatedButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => Text(provider1.state.name),
            ),
            child: const Text('Name'),
          ),
        ]),
      );
}
''';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ScreenStaleProviderReadTest);
    defineReflectiveTests(ScreenPreferProviderSelectTest);
    defineReflectiveTests(ScreenSelectBuilderMismatchTest);
    defineReflectiveTests(ScreenSelectMutableObjectTest);
    defineReflectiveTests(ScreenUntypedProviderBuilderTest);
    defineReflectiveTests(ScreenUnguardedNotifyTest);
    defineReflectiveTests(ScreenUnstoredSubscriptionTest);
    defineReflectiveTests(ScreenUnremovedListenerTest);
  });
}

abstract base class _ScreenTest extends ProviderRuleTest {
  AbstractAnalysisRule get ruleUnderTest;

  @override
  void setUp() {
    rule = ruleUnderTest;
    super.setUp();
  }

  Future<void> test_noFalsePositive() async {
    // Arrange
    final code = stateSource(notifierScreen);

    // Assert
    await assertNoDiagnostics(code);
  }
}

@reflectiveTest
final class ScreenStaleProviderReadTest extends _ScreenTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => StaleProviderRead();
}

@reflectiveTest
final class ScreenPreferProviderSelectTest extends _ScreenTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => PreferProviderSelect();
}

@reflectiveTest
final class ScreenSelectBuilderMismatchTest extends _ScreenTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => SelectBuilderMismatch();
}

@reflectiveTest
final class ScreenSelectMutableObjectTest extends _ScreenTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => SelectMutableObject();
}

@reflectiveTest
final class ScreenUntypedProviderBuilderTest extends _ScreenTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => UntypedProviderBuilder();
}

@reflectiveTest
final class ScreenUnguardedNotifyTest extends _ScreenTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => UnguardedNotify();
}

@reflectiveTest
final class ScreenUnstoredSubscriptionTest extends _ScreenTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => UnstoredSubscription();
}

@reflectiveTest
final class ScreenUnremovedListenerTest extends _ScreenTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => UnremovedListener();
}
