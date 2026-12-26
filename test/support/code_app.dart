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

import 'dart:convert';
import 'dart:io';

import 'package:fiber_app_lints/code.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The few classes of Flutter the checks of the code read.
const String _flutter = '''
abstract class Widget {
  const Widget({Key? key});
}

class Key {
  const Key(String value);
}

abstract class StatelessWidget extends Widget {
  const StatelessWidget({super.key});
}

abstract class StatefulWidget extends Widget {
  const StatefulWidget({super.key});
}

abstract class State<T extends StatefulWidget> {}

class BuildContext {}
''';

/// The providers of `fiber_app`, where the checks expect them.
const String _provider = '''
import 'package:flutter/widgets.dart';

abstract class ProviderNotifier<S> {
  ProviderNotifier(this.state);

  final S state;

  void notifyListeners() {}

  void dispose() {}
}

class Provider<T> extends Widget {
  const Provider({required T Function(BuildContext) create, Object? builder});
}

class ProviderBuilder<T> extends Widget {
  const ProviderBuilder({Object? select, Object? builder});
}
''';

/// The annotation of the views.
const String _navigatorView = '''
final class NavigatorView {
  const NavigatorView({required String name, bool isInitial = false});
}
''';

/// The library an app imports.
const String _fiberApp = '''
export 'package:flutter/widgets.dart';

export 'src/navigator/navigator_view.dart';
export 'src/state/provider.dart';
''';

/// An app in a temporary folder that holds [files], by path from its root,
/// and resolves `package:fiber_app/mobile.dart` and
/// `package:flutter/widgets.dart`. Its package is `app`.
Directory codeApp(Map<String, String> files) {
  final root = Directory.systemTemp.createTempSync('unused_code');
  addTearDown(() => root.deleteSync(recursive: true));
  void write({required String path, required String content}) => File(p.join(root.path, path))
    ..createSync(recursive: true)
    ..writeAsStringSync(content);
  write(path: 'flutter/lib/widgets.dart', content: _flutter);
  write(path: 'fiber_app/lib/mobile.dart', content: _fiberApp);
  write(path: 'fiber_app/lib/src/state/provider.dart', content: _provider);
  write(path: 'fiber_app/lib/src/navigator/navigator_view.dart', content: _navigatorView);
  write(path: 'app/pubspec.yaml', content: 'name: app\n');
  write(
    path: 'app/.dart_tool/package_config.json',
    content: jsonEncode(<String, Object>{
      'configVersion': 2,
      'packages': const <String>['app', 'fiber_app', 'flutter']
          .map<Object>(
            (name) => <String, String>{
              'name': name,
              'rootUri': name == 'app' ? '../' : p.toUri(p.join(root.path, name)).toString(),
              'packageUri': 'lib/',
            },
          )
          .toList(),
    }),
  );
  for (final MapEntry(key: path, value: code) in files.entries) {
    write(path: 'app/$path', content: code);
  }
  return Directory(p.join(root.path, 'app'));
}

/// The declarations of [app] nothing uses, each as its kind and its name,
/// such as `widget TaskTile`.
Future<List<String>> unusedIn({required Directory app, bool isTestIncluded = false}) async => (await UnusedCode.find(
  package: app.path,
  isTestIncluded: isTestIncluded,
)).map((declaration) => '${declaration.kind.name} ${declaration.name}').toList();

/// The text of the file at [path] of [app].
String readIn({required Directory app, required String path}) => File(p.join(app.path, path)).readAsStringSync();
