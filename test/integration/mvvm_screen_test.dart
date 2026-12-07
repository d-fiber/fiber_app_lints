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
import 'package:fiber_app_lints/src/rules/select/prefer_provider_select.dart';
import 'package:fiber_app_lints/src/rules/select/select_builder_mismatch.dart';
import 'package:fiber_app_lints/src/rules/select/select_mutable_object.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../support/provider/provider_rule_test_base.dart';

/// A realistic, correctly written MVVM screen: a view model fed by a stream,
/// with listeners, controllers, computed getters and guarded setters; a
/// screen with StreamBuilder, ListView.builder, callbacks, tear-offs,
/// dialogs, menus and routes. No rule may report anything on it.
const chatScreen = r'''
import 'package:fiber_app/fiber_app.dart';

class Message {
  const Message(this.id, this.text);
  final String id;
  final String text;
}

class User {
  const User(this.name);
  final String name;
}

class ChatState {
  const ChatState({
    this.messages = const [],
    this.isSending = false,
    this.error,
  });
  final List<Message> messages;
  final bool isSending;
  final String? error;
}

class ChatViewModel extends ChangeNotifier {
  ChatViewModel(this._incoming) {
    _incoming.listen((m) {
      state = ChatState(messages: [...state.messages, m]);
      notifyListeners();
    });
    draftController.addListener(() => notifyListeners());
  }

  final Stream<Message> _incoming;
  final TextEditingController draftController = TextEditingController();
  final formKey = GlobalKey<Object>();
  final String roomName = 'general';

  ChatState state = const ChatState();
  User? user;
  int lastOnlineCount = 0;
  Future<List<Message>> history = Future.value(const []);

  Stream<int> get onlineCount => Stream.value(lastOnlineCount);
  bool get canSend => draftController.text.isNotEmpty && !state.isSending;
  String get title => '$roomName (${state.messages.length})';

  String _filter = '';
  String get filter => _filter;
  set filter(String value) {
    if (_filter == value) return;
    _filter = value;
    notifyListeners();
  }

  List<Message> _selection = const [];
  set selection(List<Message> value) {
    if (!identical(_selection, value)) {
      _selection = value;
      notifyListeners();
    }
  }

  set error(String value) {
    state = ChatState(messages: state.messages, error: value);
    notifyListeners();
  }

  Stream<String> watchTyping() => Stream.value('');
  Message messageAt(int i) => state.messages[i];
  void send() {}
  void open(Message m) {}
  void delete(String id) {}
  Future<void> refresh() async {}
}

class MessageTile extends Widget {
  const MessageTile({
    required Message message,
    void Function()? onTap,
    void Function(String)? onDelete,
  });
}

class Header extends Widget {
  const Header(ChatViewModel provider);
}

Widget chatScreen(Stream<Message> incoming) => Provider(
      create: (_) => ChatViewModel(incoming),
      builder: (context, provider, child) => Form(
        key: provider.formKey,
        child: Column(children: [
          Text(provider.roomName),
          Header(provider),
          StreamBuilder<int>(
            stream: provider.onlineCount,
            initialData: provider.lastOnlineCount,
            builder: (context, snap) => Text('${snap.data}'),
          ),
          StreamBuilder<String>(
            stream: provider.watchTyping(),
            builder: (context, snap) => Text(snap.data ?? ''),
          ),
          FutureBuilder<List<Message>>(
            future: provider.history,
            builder: (context, snap) => Text('${snap.data?.length}'),
          ),
          ProviderBuilder<ChatViewModel>(
            select: (p) => p.title,
            builder: (p) => Text(p.title),
          ),
          ProviderBuilder<ChatViewModel>(
            select: (p) => p.user?.name,
            builder: (p) => Text(p.user?.name ?? 'anonymous'),
          ),
          ProviderBuilder<ChatViewModel>(
            select: (p) => p.state.messages,
            builder: (p) => RefreshIndicator(
              onRefresh: p.refresh,
              child: ListView.builder(
                itemCount: p.state.messages.length,
                itemBuilder: (context, i) => MessageTile(
                  message: p.state.messages[i],
                  onTap: () => p.open(p.state.messages[i]),
                  onDelete: p.delete,
                ),
              ),
            ),
          ),
          ProviderBuilder<ChatViewModel>(
            select: (p) => [p.canSend, p.state.error],
            builder: (p) => Column(children: [
              if (p.state.error != null) Text(p.state.error!),
              ElevatedButton(
                onPressed: p.canSend ? p.send : null,
                child: const Text('Send'),
              ),
            ]),
          ),
          ProviderBuilder<ChatViewModel>(builder: (p) => Header(p)),
          TextField(
            controller: provider.draftController,
            onChanged: (v) => provider.filter = v,
          ),
          TextFormField(initialValue: provider.filter, onChanged: (v) {}),
          ElevatedButton(
            onPressed: () {
              if (provider.state.messages.isEmpty) return;
              showDialog<void>(
                context: context,
                builder: (_) => Text(provider.state.messages.last.text),
              );
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => Text(provider.title)),
              );
            },
            child: const Text('Last'),
          ),
          PopupMenuButton<String>(
            itemBuilder: (_) => [
              for (final m in provider.state.messages)
                PopupMenuItem(child: Text(m.text)),
            ],
          ),
          ElevatedButton(onPressed: provider.send, child: Text(provider.roomName)),
        ]),
      ),
    );
''';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(MvvmStaleProviderReadTest);
    defineReflectiveTests(MvvmPreferProviderSelectTest);
    defineReflectiveTests(MvvmSelectBuilderMismatchTest);
    defineReflectiveTests(MvvmSelectMutableObjectTest);
    defineReflectiveTests(MvvmUntypedProviderBuilderTest);
    defineReflectiveTests(MvvmUnguardedNotifyTest);
  });
}

abstract base class _MvvmTest extends ProviderRuleTest {
  AbstractAnalysisRule get ruleUnderTest;

  @override
  void setUp() {
    rule = ruleUnderTest;
    super.setUp();
  }

  Future<void> test_noFalsePositive() async {
    // Arrange
    const code = chatScreen;

    // Assert
    await assertNoDiagnostics(code);
  }
}

@reflectiveTest
final class MvvmStaleProviderReadTest extends _MvvmTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => StaleProviderRead();
}

@reflectiveTest
final class MvvmPreferProviderSelectTest extends _MvvmTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => PreferProviderSelect();
}

@reflectiveTest
final class MvvmSelectBuilderMismatchTest extends _MvvmTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => SelectBuilderMismatch();
}

@reflectiveTest
final class MvvmSelectMutableObjectTest extends _MvvmTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => SelectMutableObject();
}

@reflectiveTest
final class MvvmUntypedProviderBuilderTest extends _MvvmTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => UntypedProviderBuilder();
}

@reflectiveTest
final class MvvmUnguardedNotifyTest extends _MvvmTest {
  @override
  AbstractAnalysisRule get ruleUnderTest => UnguardedNotify();
}
