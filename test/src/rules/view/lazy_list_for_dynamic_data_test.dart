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

import 'package:fiber_app_lints/src/rules/view/lazy_list_for_dynamic_data.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(LazyListForDynamicDataTest);
  });
}

/// The lists of Flutter the rule reads.
const String _lists = '''
import 'framework.dart';

class Column extends Widget {
  const Column({List<Widget> children = const <Widget>[]});
}

class Row extends Widget {
  const Row({List<Widget> children = const <Widget>[]});
}

class SingleChildScrollView extends Widget {
  const SingleChildScrollView({Widget? child});
}

class Center extends Widget {
  const Center({Widget? child});
}

class ListView extends Widget {
  ListView({List<Widget> children = const <Widget>[]});

  ListView.builder({required int itemCount, required Widget Function(BuildContext context, int index) itemBuilder});
}
''';

@reflectiveTest
final class LazyListForDynamicDataTest extends AppRuleTest {
  static const String _file = 'src/features/tasks/widgets/task_list.dart';

  @override
  void setUp() {
    rule = LazyListForDynamicData();
    super.setUp();
    newFile('/package/flutter/lib/src/widgets/lists.dart', _lists);
    newFile(
      '/package/flutter/lib/widgets.dart',
      "export 'src/painting/painting.dart';\n"
          "export 'src/widgets/framework.dart';\n"
          "export 'src/widgets/lists.dart';\n"
          "export 'src/widgets/navigator.dart';\n"
          "export 'src/widgets/text.dart';\n",
    );
  }

  Future<void> test_listViewOfData() {
    // Arrange
    final code = source('''
Widget tasks(List<String> titles) => ListView(children: titles.map((title) => Text(title)).toList());
''');

    // Assert
    return assertInFile(file: _file, code: code, at: <String>['ListView(^children^: titles']);
  }

  Future<void> test_columnThatIsTheList() {
    // Arrange
    final code = source('''
final class ItemColumn extends StatelessWidget {
  final List<String> items;

  const ItemColumn({required this.items});

  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('title'),
        ...items.where((item) => item.isNotEmpty).map((item) => Text(item)),
      ],
    );
  }
}

Widget recent(Iterable<String> recent) => SingleChildScrollView(
  child: Column(children: [for (final query in recent) Text(query)]),
);
''');

    // Assert
    return assertInFile(
      file: _file,
      code: code,
      at: <String>['Column(\n      ^children^: [', 'Column(^children^: [for'],
    );
  }

  Future<void> test_columnReturnedByABuilder() {
    // Arrange
    final code = source('''
final class Lists {
  final Widget Function(int) itemBuilder;

  const Lists({required this.itemBuilder});
}

Lists lists(List<String> items) => Lists(
  itemBuilder: (index) {
    return Column(children: items.map((item) => Text(item)).toList());
  },
);
''');

    // Assert
    return assertInFile(file: _file, code: code, at: <String>['Column(^children^: items']);
  }

  Future<void> test_columnThatIsAPartOfTheScreen() {
    // Arrange
    final code = source('''
final class ProblemList extends StatelessWidget {
  final List<String> problems;

  const ProblemList({required this.problems});

  Widget build(BuildContext context) {
    return Center(child: Column(children: problems.map((problem) => Text(problem)).toList()));
  }

  Widget layoutOf(List<Widget> samples) => Column(children: samples.map((sample) => Center(child: sample)).toList());
}
''');

    // Assert
    return assertInFile(file: _file, code: code);
  }

  Future<void> test_fixedOrBoundedLists() {
    // Arrange
    final code = source('''
enum Mode { light, dark }

const List<String> _labels = <String>['a', 'b'];
const int _maxRecent = 5;

extension on List<String> {
  Iterable<String> take(int count) => this;
}

Widget modes() => ListView(children: Mode.values.map((mode) => Text(mode.toString())).toList());

Widget labels() => ListView(children: _labels.map((label) => Text(label)).toList());

Widget literal() => ListView(children: <String>['a', 'b'].map((label) => Text(label)).toList());

Widget recent(List<String> queries) => ListView(children: queries.take(_maxRecent).map((query) => Text(query)).toList());

Widget bars(List<double> ratios) => Row(children: ratios.map((ratio) => Text(ratio.toString())).toList());

Widget lazy(List<String> titles) => ListView.builder(itemCount: titles.length, itemBuilder: (context, index) => Text(titles[index]));
''');

    // Assert
    return assertInFile(file: _file, code: code);
  }
}
