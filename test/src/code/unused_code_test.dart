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

@Timeout(Duration(minutes: 2))
library;

import 'package:fiber_app_lints/code.dart';
import 'package:fiber_app_lints/src/analysis/view/view_route.dart';
import 'package:test/test.dart';

import '../../support/code_app.dart';

const String _addTask = 'lib/src/features/tasks/add_task/add_task_view.dart';

const String _tasksProvider = 'lib/src/features/tasks/tasks/tasks_provider.dart';

const String _tile = 'lib/src/features/tasks/widgets/task_tile.dart';

const String _counterProvider = 'lib/src/features/counter/counter_provider.dart';

const String _counterView = 'lib/src/features/counter/counter_view.dart';

const String _formProvider = 'lib/src/features/form/form_provider.dart';

const String _formView = 'lib/src/features/form/form_view.dart';

const String _settingsView = 'lib/src/features/settings/settings_view.dart';

/// The view `AddTaskView`, annotated with [annotation].
String _view([String annotation = "name: 'addTask'"]) =>
    "import 'package:fiber_app/mobile.dart';\n\n"
    '@NavigatorView($annotation)\n'
    'final class AddTaskView extends StatelessWidget {\n'
    '  const AddTaskView();\n'
    '}\n';

/// A file with the widget `TaskTile`, and [more] after it.
String _tileCode([String more = '']) =>
    "import 'package:fiber_app/mobile.dart';\n\n"
    'final class TaskTile extends StatelessWidget {\n'
    '  const TaskTile();\n'
    '}\n'
    '$more';

/// A provider of a counter, alone in its file.
const String _counter = '''
import 'package:fiber_app/mobile.dart';

final class CounterState {
  CounterState({required this.count});

  int count;
}

final class CounterProvider extends ProviderNotifier<CounterState> {
  CounterProvider() : super(CounterState(count: 0));
}
''';

/// A view that creates the provider of the counter, so it is used.
const String _counterViewCode = '''
import 'package:fiber_app/mobile.dart';

import 'counter_provider.dart';

final class CounterView extends StatelessWidget {
  const CounterView();

  CounterProvider create() => CounterProvider();
}
''';

/// A view of the settings with [constants] above it.
String _settings(String constants) =>
    "import 'package:fiber_app/mobile.dart';\n\n"
    '$constants\n'
    'final class SettingsView extends StatelessWidget {\n'
    '  const SettingsView();\n'
    '}\n';

void main() {
  group('routes', () {
    test('the route follows the folders of the view', () {
      // Act
      final add = ViewRoute.of(path: _addTask, name: 'add_task').members;
      final settings = ViewRoute.of(path: _settingsView, name: 'settings').members;
      final cart = ViewRoute.of(path: 'lib/src/features/shop/shop_view.dart', name: 'cart').members;
      final review = ViewRoute.of(path: 'lib/src/features/cart_review/cart_review_view.dart', name: 'cart_review');

      // Assert
      expect(add, <String>['tasks', 'addTask']);
      expect(settings, <String>['settings']);
      expect(cart, <String>['shop', 'cart']);
      expect(review.members, <String>['cartReview']);
    });

    const opened = <String, String>{
      'by a provider': 'void open(dynamic context) => context.navigator.tasks.addTask();\n',
      'on several lines, through replace':
          'void open(dynamic context) => context.navigator\n    .replace\n    .tasks\n    .addTask();\n',
      'through reset': 'void open(dynamic context) => context.navigator.reset.tasks.addTask();\n',
      'through its location': 'final Object where = AppLocations.tasks.addTask();\n',
    };
    for (final MapEntry(key: how, value: code) in opened.entries) {
      test('a view opened $how is used', () async {
        // Arrange
        final app = codeApp(<String, String>{_addTask: _view(), _tasksProvider: code});

        // Act
        final unused = await unusedIn(app: app);

        // Assert
        expect(unused, isNot(contains('route AddTaskView')));
      });
    }

    test('a view no file opens is listed with its route', () async {
      // Arrange
      final app = codeApp(<String, String>{_addTask: _view()});

      // Act
      final unused = await UnusedCode.find(package: app.path);

      // Assert
      expect(unused.map((declaration) => declaration.listed).toList(), <String>[
        '$_addTask:4 AddTaskView: a view no file opens (context.navigator.tasks.addTask)',
      ]);
      expect(unused.single.changes, isEmpty);
    });

    const notOpened = <String, String>{
      'another route only':
          'void open(dynamic context, dynamic provider) {\n'
          '  context.navigator.tasks.addTaskLater();\n'
          '  context.navigator.addTask();\n'
          '  provider.addTask();\n'
          '}\n',
      'a comment or a string':
          '// context.navigator.tasks.addTask();\n'
          "const String help = 'context.navigator.tasks.addTask()';\n",
    };
    for (final MapEntry(key: what, value: code) in notOpened.entries) {
      test('$what does not open a view', () async {
        // Arrange
        final app = codeApp(<String, String>{_addTask: _view(), _tasksProvider: code});

        // Act
        final unused = await unusedIn(app: app);

        // Assert
        expect(unused, contains('route AddTaskView'));
      });
    }

    test('the generated routes do not open a view', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _addTask: _view(),
        'lib/gen/app/routes.g.dart': 'void open(dynamic navigator) => navigator.tasks.addTask();\n',
      });

      // Act
      final unused = await unusedIn(app: app);

      // Assert
      expect(unused, contains('route AddTaskView'));
    });

    test('a test opens a view only with isTestIncluded', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _addTask: _view(),
        'test/add_task_test.dart': 'void open(dynamic context) => context.navigator.tasks.addTask();\n',
      });

      // Act
      final unused = await unusedIn(app: app);
      final withTests = await unusedIn(app: app, isTestIncluded: true);

      // Assert
      expect(unused, contains('route AddTaskView'));
      expect(withTests, isNot(contains('route AddTaskView')));
    });

    test('the initial view, a view without annotation and a widget are never listed', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _addTask: _view("name: 'addTask', isInitial: true"),
        _settingsView: _settings(''),
        'lib/src/features/tasks/widgets/task_view.dart':
            "import 'package:fiber_app/mobile.dart';\n\n"
            "@NavigatorView(name: 'task_view')\n"
            'final class TaskView extends StatelessWidget {\n'
            '  const TaskView();\n'
            '}\n',
      });

      // Act
      final unused = await unusedIn(app: app);

      // Assert
      expect(unused.where((found) => found.startsWith('route ')), isEmpty);
    });

    test('the main view of its folder is opened by the name of the folder', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _settingsView: _settings('').replaceFirst('final class', "@NavigatorView(name: 'settings')\nfinal class"),
        _tasksProvider: 'void open(dynamic context) => context.navigator.settings();\n',
      });

      // Act
      final unused = await unusedIn(app: app);

      // Assert
      expect(unused, isNot(contains('route SettingsView')));
    });
  });

  group('providers', () {
    test('a provider a view creates is used', () async {
      // Arrange
      final app = codeApp(<String, String>{_counterProvider: _counter, _counterView: _counterViewCode});

      // Act
      final unused = await unusedIn(app: app);

      // Assert
      expect(unused, isNot(contains('provider CounterProvider')));
    });

    test('a provider no view creates is listed with the file of its view', () async {
      // Arrange
      final app = codeApp(<String, String>{_counterProvider: _counter});

      // Act
      final unused = await UnusedCode.find(package: app.path);

      // Assert
      expect(
        unused.map((declaration) => declaration.listed),
        contains(
          '$_counterProvider:9 CounterProvider: a provider no view creates '
          '(create it in counter_view.dart, or remove it)',
        ),
      );
    });

    test('a provider named outside a view, or in a comment or a string of a view, is listed', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _counterProvider: _counter,
        'lib/src/features/counter/widgets/counter_tile.dart':
            "import '../counter_provider.dart';\n\nCounterProvider create() => CounterProvider();\n",
        _counterView: "// The shell creates CounterProvider.\nconst String name = 'CounterProvider';\n",
      });

      // Act
      final unused = await unusedIn(app: app);

      // Assert
      expect(unused, contains('provider CounterProvider'));
    });

    test('a provider created in an interpolation of a view is used', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _counterProvider: _counter,
        _counterView: "import 'counter_provider.dart';\n\nString name() => '\${CounterProvider()}';\n",
      });

      // Act
      final unused = await unusedIn(app: app);

      // Assert
      expect(unused, isNot(contains('provider CounterProvider')));
    });

    test('a provider only a test creates is used with isTestIncluded', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _counterProvider: _counter,
        'test/counter_test.dart':
            "import 'package:app/src/features/counter/counter_provider.dart';\n\n"
            'void main() => CounterProvider();\n',
      });

      // Act
      final unused = await unusedIn(app: app);
      final withTests = await unusedIn(app: app, isTestIncluded: true);

      // Assert
      expect(unused, contains('provider CounterProvider'));
      expect(withTests, isNot(contains('provider CounterProvider')));
    });
  });

  group('members of providers', () {
    const provider = '''
import 'package:fiber_app/mobile.dart';

final class FormState {
  String title = '';

  String _draft = '';
}

final class FormProvider extends ProviderNotifier<FormState> {
  static const int maxLength = 40;

  FormProvider() : super(FormState());

  void save() => state.title = state._draft;

  void reset() {}

  void clear() {}

  void undo() {}

  @override
  void dispose() {}
}

extension FormStateExtension on FormState {
  String get titleText => title;

  bool get isEmpty => title.isEmpty;
}

extension on FormProvider {
  void forgotten() {}
}
''';

    Future<List<String>> membersWith({required Map<String, String> files, bool isTestIncluded = false}) async {
      final app = codeApp(<String, String>{_formProvider: provider, ...files});
      return <String>[
        for (final found in await unusedIn(app: app, isTestIncluded: isTestIncluded))
          if (found.startsWith('providerMember ')) found.substring('providerMember '.length),
      ];
    }

    test('a public member no view reads is listed, a private one and an override never are', () async {
      // Act
      final unused = await membersWith(
        files: <String, String>{
          _formView:
              "import 'form_provider.dart';\n\nString read(FormProvider provider) => provider.state.titleText;\n",
        },
      );

      // Assert
      expect(unused, <String>[
        'FormState.title',
        'FormProvider.maxLength',
        'FormProvider.save',
        'FormProvider.reset',
        'FormProvider.clear',
        'FormProvider.undo',
        'FormStateExtension.isEmpty',
      ]);
    });

    test('the reads of a view are its calls, cascades, variables, null checks and statics', () async {
      // Act
      final unused = await membersWith(
        files: <String, String>{
          _formView: '''
import 'form_provider.dart';

String read(FormProvider provider) {
  provider
    ..save()
    ..reset();
  final state = provider.state;
  return state.titleText;
}

void clear(FormProvider? provider) => provider?.clear();

void undo(FormProvider? provider) => provider!.undo();

int limit() => FormProvider.maxLength;
''',
        },
      );

      // Assert
      expect(unused, <String>['FormState.title', 'FormStateExtension.isEmpty']);
    });

    test('the parameters of the callbacks of a provider, a typed one and a tear-off read it', () async {
      // Act
      final unused = await membersWith(
        files: <String, String>{
          _formView: '''
import 'package:fiber_app/mobile.dart';

import 'form_provider.dart';

Object build() => [
  ProviderBuilder<FormProvider>(
    select: (p) => [p.state.title],
    builder: (p) => p.state.titleText,
  ),
  Provider<FormProvider>(create: (_) => FormProvider(), builder: (context, form, child) => form.save),
  (FormProvider typed) => typed.reset(),
  (FormProvider other) => other.clear,
];
''',
        },
      );

      // Assert
      expect(unused, <String>['FormProvider.maxLength', 'FormProvider.undo', 'FormStateExtension.isEmpty']);
    });

    test('every view of the folder reads it, a widget or a test only with isTestIncluded for the test', () async {
      // Arrange
      final files = <String, String>{
        _formView: "import 'form_provider.dart';\n\nvoid save(FormProvider provider) => provider.save();\n",
        'lib/src/features/form/form_sheet_view.dart':
            "import 'form_provider.dart';\n\nvoid reset(FormProvider provider) => provider.reset();\n",
        'lib/src/features/form/widgets/form_clear.dart':
            "import '../form_provider.dart';\n\nvoid clear(FormProvider provider) => provider.clear();\n",
        'test/form_test.dart':
            "import 'package:app/src/features/form/form_provider.dart';\n\n"
            'void main() {\n  final provider = FormProvider();\n  provider.undo();\n}\n',
      };

      // Act
      final unused = await membersWith(files: files);
      final withTests = await membersWith(files: files, isTestIncluded: true);

      // Assert
      expect(unused, containsAll(<String>['FormProvider.clear', 'FormProvider.undo']));
      expect(unused, isNot(contains('FormProvider.save')));
      expect(unused, isNot(contains('FormProvider.reset')));
      expect(withTests, contains('FormProvider.clear'));
      expect(withTests, isNot(contains('FormProvider.undo')));
    });

    test('a view with syntax errors is still read', () async {
      // Act
      final unused = await membersWith(
        files: <String, String>{
          _formView: "import 'form_provider.dart';\n\nString read(FormProvider provider) {\n  provider.save(\n",
        },
      );

      // Assert
      expect(unused, isNot(contains('FormProvider.save')));
    });
  });

  group('widgets', () {
    test('a widget a view or another widget builds is used', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _tile: _tileCode(),
        'lib/src/features/tasks/tasks/tasks_view.dart':
            "import '../widgets/task_tile.dart';\n\nObject build() => const TaskTile();\n",
        'lib/src/features/tasks/widgets/task_badge.dart':
            "import 'package:fiber_app/mobile.dart';\n\n"
            'final class TaskBadge extends StatelessWidget {\n  const TaskBadge();\n}\n',
        'lib/src/features/tasks/widgets/task_list.dart':
            "import 'task_badge.dart';\n\nfinal List<TaskBadge> badges = <TaskBadge>[];\n",
      });

      // Act
      final unused = await unusedIn(app: app);

      // Assert
      expect(unused, isNot(contains('widget TaskTile')));
      expect(unused, isNot(contains('widget TaskBadge')));
    });

    test('a widget no other file builds is listed, with the deletion of its file and of its imports', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _tile: _tileCode('\nconst TaskTile _first = TaskTile();\n'),
        'lib/src/features/tasks/tasks/tasks_view.dart':
            "import '../widgets/task_tile.dart';\n// TaskTile is gone.\nconst String name = 'TaskTile';\n",
      });

      // Act
      final unused = await UnusedCode.find(package: app.path);

      // Assert
      final widget = unused.singleWhere((declaration) => declaration.kind == UnusedCodeKind.widget);
      expect(widget.listed, '$_tile:3 TaskTile: a widget no screen builds');
      expect(widget.changes.first.isDeletion, isTrue);
      expect(widget.changes, hasLength(2));
    });

    test('a widget only a test builds is used with isTestIncluded', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _tile: _tileCode(),
        'test/task_tile_test.dart':
            "import 'package:app/src/features/tasks/widgets/task_tile.dart';\n\n"
            'Object build() => const TaskTile();\n',
      });

      // Act
      final unused = await unusedIn(app: app);
      final withTests = await unusedIn(app: app, isTestIncluded: true);

      // Assert
      expect(unused, contains('widget TaskTile'));
      expect(withTests, isNot(contains('widget TaskTile')));
    });

    const exports = <String, String>{
      'a relative export': "export 'widgets/task_tile.dart';\n",
      'a package export': "export 'package:app/src/features/tasks/widgets/task_tile.dart';\n",
    };
    for (final MapEntry(key: how, value: code) in exports.entries) {
      test('a widget exported by $how is used', () async {
        // Arrange
        final app = codeApp(<String, String>{_tile: _tileCode(), 'lib/src/features/tasks/widgets.dart': code});

        // Act
        final unused = await unusedIn(app: app);

        // Assert
        expect(unused, isNot(contains('widget TaskTile')));
      });
    }

    test('the export of another file of the same name is no use', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _tile: _tileCode(),
        'lib/src/features/other/widgets/task_tile.dart': 'final int other = 1;\n',
        'lib/src/common/widgets.dart': "export 'package:app/src/features/other/widgets/task_tile.dart';\n",
      });

      // Act
      final unused = await unusedIn(app: app);

      // Assert
      expect(unused, contains('widget TaskTile'));
    });

    test('a typedef or a tear-off uses a widget', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _tile: _tileCode(),
        'lib/src/features/tasks/tasks/tasks_view.dart':
            "import '../widgets/task_tile.dart';\n\ntypedef Tile = TaskTile;\nfinal Object make = TaskTile.new;\n",
      });

      // Act
      final unused = await unusedIn(app: app);

      // Assert
      expect(unused, isNot(contains('widget TaskTile')));
    });

    test('private widgets, states, widgets outside widgets/ and generated files are never listed', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _tile:
            "import 'package:fiber_app/mobile.dart';\n\n"
            'final class _Badge extends StatelessWidget {\n  const _Badge();\n}\n\n'
            'final class TaskTileState extends State<StatefulWidget> {}\n\n'
            'const Object _badge = _Badge();\n',
        'lib/src/features/tasks/task_card.dart': _tileCode().replaceAll('TaskTile', 'TaskCard'),
        'lib/src/features/tasks/widgets/task_row.g.dart': _tileCode().replaceAll('TaskTile', 'TaskRow'),
      });

      // Act
      final unused = await unusedIn(app: app);

      // Assert
      expect(unused.where((found) => found.startsWith('widget ')), isEmpty);
    });

    test('a widget whose file declares more is listed without a change', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _tile: _tileCode('\nint helper() => 1;\n'),
        'lib/main.dart': "import 'src/features/tasks/widgets/task_tile.dart';\n\nfinal int value = helper();\n",
      });

      // Act
      final unused = await UnusedCode.find(package: app.path);

      // Assert
      final widget = unused.singleWhere((declaration) => declaration.kind == UnusedCodeKind.widget);
      expect(widget.changes, isEmpty);
      expect(widget.detail, 'its file declares more, remove it by hand');
    });
  });

  group('constants', () {
    test('a public constant no code reads is listed with its removal', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _settingsView: _settings("/// The address of the support.\nconst String supportEmail = 'help@fiber.dev';\n"),
      });

      // Act
      final unused = await UnusedCode.find(package: app.path);
      CodeChange.apply(unused.expand((declaration) => declaration.changes).toList());

      // Assert
      expect(unused.single.listed, '$_settingsView:4 supportEmail: a constant no code reads');
      expect(
        readIn(app: app, path: _settingsView),
        "import 'package:fiber_app/mobile.dart';\n\nfinal class SettingsView extends StatelessWidget {\n  const SettingsView();\n}\n",
      );
    });

    test('a constant of a shared declaration is removed with its comma only', () async {
      // Arrange
      final app = codeApp(<String, String>{_settingsView: _settings('const int a = 1, b = 2;\nfinal int c = b;\n')});

      // Act
      final unused = await UnusedCode.find(package: app.path);
      CodeChange.apply(
        unused
            .where((declaration) => declaration.kind == UnusedCodeKind.constant)
            .expand((declaration) => declaration.changes)
            .toList(),
      );

      // Assert
      expect(unused.map((declaration) => '${declaration.kind.name} ${declaration.name}'), <String>[
        'constant a',
        'localConstant b',
        'constant c',
      ]);
      expect(readIn(app: app, path: _settingsView), _settings('const int b = 2;\n'));
    });

    test('a constant only its file and its parts read is listed, renamed private with its uses', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _settingsView: _settings(
          "part 'settings_parts.dart';\n\nconst double gap = 8;\n\nconst double twice = gap * 2;\n",
        ).replaceFirst('const SettingsView();', 'const SettingsView();\n\n  double get space => twice;'),
        'lib/src/features/settings/settings_parts.dart':
            "part of 'settings_view.dart';\n\nfinal double half = gap / 2;\n",
      });

      // Act
      final unused = await UnusedCode.find(package: app.path);
      CodeChange.apply(
        unused
            .where((declaration) => declaration.kind == UnusedCodeKind.localConstant)
            .expand((declaration) => declaration.changes)
            .toList(),
      );

      // Assert
      expect(
        unused.map((declaration) => '${declaration.kind.name} ${declaration.name}'),
        containsAll(<String>['localConstant gap', 'localConstant twice', 'constant half']),
      );
      expect(readIn(app: app, path: _settingsView), contains('const double _gap = 8;'));
      expect(readIn(app: app, path: _settingsView), contains('const double _twice = _gap * 2;'));
      expect(readIn(app: app, path: _settingsView), contains('double get space => _twice;'));
      expect(
        readIn(app: app, path: 'lib/src/features/settings/settings_parts.dart'),
        contains('final double half = _gap / 2;'),
      );
    });

    test('a constant whose private name is taken is listed without a change', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _settingsView: _settings('const double gap = 8;\nconst double _gap = 4;\nfinal double sum = gap + _gap;\n'),
        'lib/main.dart': "import 'src/features/settings/settings_view.dart';\n\nfinal double total = sum;\n",
      });

      // Act
      final unused = await UnusedCode.find(package: app.path);

      // Assert
      final gap = unused.singleWhere((declaration) => declaration.name == 'gap');
      expect(gap.kind, UnusedCodeKind.localConstant);
      expect(gap.changes, isEmpty);
      expect(gap.detail, "'_gap' is taken, rename it by hand");
    });

    test('a constant another file reads, or of an exported file, is used', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _settingsView: _settings('const double gap = 8;\n'),
        _counterView: _settings('const double margin = 8;\n').replaceAll('Settings', 'Counter'),
        'lib/main.dart':
            "import 'src/features/settings/settings_view.dart';\n\nfinal double space = gap;\n\n"
            "export 'src/features/counter/counter_view.dart';\n",
      });

      // Act
      final unused = await unusedIn(app: app);

      // Assert
      expect(unused, isNot(contains('constant gap')));
      expect(unused, isNot(contains('localConstant gap')));
      expect(unused, isNot(contains('constant margin')));
    });

    test('a comment or a string reads no constant, a test only with isTestIncluded', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _settingsView: _settings('const double gap = 8;\n'),
        'lib/main.dart': "// gap\nconst String name = 'gap';\n",
        'test/settings_test.dart':
            "import 'package:app/src/features/settings/settings_view.dart';\n\nfinal double space = gap;\n",
      });

      // Act
      final unused = await unusedIn(app: app);
      final withTests = await unusedIn(app: app, isTestIncluded: true);

      // Assert
      expect(unused, contains('constant gap'));
      expect(withTests, isNot(contains('constant gap')));
    });

    test('a constant of a widget only its file reads, or of another file, is not listed', () async {
      // Arrange
      final app = codeApp(<String, String>{
        _tile: _tileCode('\nconst double gap = 8;\nfinal double space = gap;\n'),
        'lib/src/features/tasks/tasks/tasks_view.dart':
            "import '../widgets/task_tile.dart';\n\nfinal Object tile = TaskTile();\nfinal double space = 1;\n",
        'lib/src/common/sizes.dart': 'const double unread = 1;\n',
      });

      // Act
      final unused = await unusedIn(app: app);

      // Assert
      expect(unused, isNot(contains('localConstant gap')));
      expect(unused, isNot(contains('constant unread')));
      expect(unused, contains('constant space'));
    });
  });
}
