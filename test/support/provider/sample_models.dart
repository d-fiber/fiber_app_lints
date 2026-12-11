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

/// A `ProviderNotifier` with a mutable state, in the style of `provider`.
const serverModel = r'''
import 'package:fiber_app/fiber_app.dart';

enum Status { idle, running, stopped }

class User {
  User(this.name);
  String name;
}

class Point {
  const Point(this.x, this.y);
  final int x;
  final int y;
}

class Config {
  const Config(this.host, this.tags);
  final String host;
  final List<String> tags;
}

final class ServerState {
  ServerState();
  Status status = Status.idle;
  String name = 'server';
  final List<String> logs = [];
  final Map<String, List<int>> ports = {};
  User user = User('me');
  User? owner;
  final Point origin = const Point(0, 0);
  Config config = const Config('localhost', []);
  final List<User> users = [];
  (List<String>, int) pair = ([], 0);
  DateTime? startedAt;
  Duration uptime = Duration.zero;
}

final class ProviderServer extends ProviderNotifier<ServerState> {
  ProviderServer() : super(ServerState());
  bool isBusy = false;
  final String host = 'localhost';
  final TextEditingController controller = TextEditingController();
  String get title => 'Server ${state.name}';
  String format() => state.name;
  void start() {}
  Future<void> load() async {}
  void rename(String name) {}
}
''';

/// A typical MVVM view model used by the tests.
const viewModel = r'''
import 'package:fiber_app/fiber_app.dart';

class CounterState {
  CounterState(this.count, this.title, this.items);
  final int count;
  final String title;
  final List<String> items;
}

class ProviderCounter extends ChangeNotifier {
  CounterState state = CounterState(0, '', []);
  bool isLoading = false;
  final ValueNotifier<int> ticks = ValueNotifier(0);
  final String apiUrl = 'https://example.com';
  String get label => 'Count: ${state.count}';
  String format() => '${state.count}';
  void increment() {}
  Future<void> load() async {}
  void rename(String value) {}
}
''';

/// A `ProviderNotifier` with `Versioned` values and a search written in the
/// plain style (`isSearching` / `searchError` fields, an async method that
/// returns when the notifier is disposed).
const feedModel = r'''
import 'package:fiber_app/fiber_app.dart';

class Profile {
  Profile(this.name);
  String name;
}

class Slot<T> implements Versioned {
  T? value;
  bool isLoading = false;
  int _version = 0;
  @override
  int get version => _version;
  void set(T newValue) {
    value = newValue;
    isLoading = false;
    _version++;
  }

  String describe() => isLoading ? '...' : '$value';
}

class Cart implements Versioned {
  final List<String> items = [];
  int _version = 0;
  @override
  int get version => _version;
  void add(String item) {
    items.add(item);
    _version++;
  }
}

final class FeedState {
  final Slot<Profile> user = Slot();
  final Slot<List<String>> posts = Slot();
  final Cart cart = Cart();
  int count = 0;
}

final class ProviderFeed extends ProviderNotifier<FeedState> {
  ProviderFeed() : super(FeedState());
  bool isSearching = false;
  Object? searchError;
  List<String> results = [];

  Future<List<String>> fetch(String query) async => [query];

  Future<void> search(String query) async {
    isSearching = true;
    notifyListeners();
    try {
      final found = await fetch(query);
      if (isDisposed) return;
      results = found;
      searchError = null;
    } on Exception catch (e) {
      if (isDisposed) return;
      searchError = e;
    }
    isSearching = false;
    notifyListeners();
  }

  Future<void> refresh() async {}
}
''';
