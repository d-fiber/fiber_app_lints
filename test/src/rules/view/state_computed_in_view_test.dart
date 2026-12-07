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

import 'package:fiber_app_lints/src/rules/view/state_computed_in_view.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(StateComputedInViewTest);
  });
}

/// The provider of a form, alone in its file.
const String _provider = '''
import 'package:fiber_app/fiber_app.dart';

enum FormError { empty }

final class FormState {
  FormError? error;
  int count = 0;
  String title = '';
  String? note;
  bool isLoading = false;
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void setTitle(String title) {}
}

extension FormStateExtension on FormState {
  String? get errorText => error == FormError.empty ? 'Empty' : null;

  bool get isEmpty => title.isEmpty;

  String lineAt(int index) => '\$index: \$title';
}
''';

@reflectiveTest
final class StateComputedInViewTest extends AppRuleTest {
  @override
  void setUp() {
    newFile('$testPackageLibPath/form/form_provider.dart', _provider);
    newFile(
      '$testPackageLibPath/gen/strings.g.dart',
      'abstract final class S {\n'
          '  static const FormStrings form = FormStrings();\n'
          '}\n'
          '\n'
          'final class FormStrings {\n'
          '  const FormStrings();\n'
          '\n'
          "  String get untitled => 'Untitled';\n"
          '}\n',
    );
    rule = StateComputedInView();
    super.setUp();
  }

  String _view(String expression) =>
      '''
import 'form_provider.dart';

Object? read(FormProvider provider) => $expression;
''';

  Future<void> test_conditional() {
    final code = _view(
      "provider.state.error == FormError.empty ? 'Empty' : null",
    );
    return assertInFile(
      file: 'form/form_view.dart',
      code: code,
      at: <String>['provider.state.error == FormError.empty'],
    );
  }

  Future<void> test_choosingWhatToShow() => assertInFile(
    file: 'form/form_view.dart',
    code: _view(
      "provider.state.error != null ? provider.state.error! : 'Ready'",
    ),
  );

  Future<void> test_testAgainstNullInAnIf() => assertInFile(
    file: 'form/form_view.dart',
    code: '''
import 'form_provider.dart';

Object? read(FormProvider provider) {
  if (provider.state.error != null) {
    return provider.state.error!;
  }
  return <Object?>[if (null == provider.state.error) provider.state.title];
}
''',
  );

  Future<void> test_negationAndFallbackPickWhatToShow() => assertInFile(
    file: 'form/form_view.dart',
    code: '''
import '../gen/strings.g.dart';
import 'form_provider.dart';

const String none = '-';

List<Object?> read(FormProvider provider) {
  final state = provider.state;
  return <Object?>[
    if (!provider.state.isLoading) provider.state.title,
    if (!(provider.state.isEmpty)) provider.state.title,
    if (!state.isLoading) state.title,
    provider.state.note ?? '',
    provider.state.note ?? 'No note',
    provider.state.note ?? none,
    provider.state.note ?? S.form.untitled,
    provider.state.error ?? FormError.empty,
  ];
}
''',
  );

  Future<void> test_aComputedFallbackOrNegationIsStillReported() {
    final code = '''
import 'form_provider.dart';

List<Object?> read(FormProvider provider) => <Object?>[
  provider.state.note ?? provider.state.lineAt(1),
  provider.state.note ?? 'Note \${provider.state.count}',
  !(provider.state.count > 2),
  provider.state.note?.length ?? 0,
];
''';
    return assertInFile(
      file: 'form/form_view.dart',
      code: code,
      at: <String>[
        'provider.state.note ?? provider.state.lineAt(1)',
        "provider.state.note ?? 'Note \${provider.state.count}'",
        '!(provider.state.count > 2)',
        'provider.state.note?.length ?? 0',
      ],
    );
  }

  Future<void> test_aFileThatIsNotAView() => assertInFile(
    file: 'form/format/count_label.dart',
    code: '''
import '../form_provider.dart';

String countLabel(FormState state) => '\${state.count}';
''',
  );

  Future<void> test_comparison() {
    final code = _view('provider.state.count > 2');
    return assertInFile(
      file: 'form/form_view.dart',
      code: code,
      at: <String>['provider.state.count > 2'],
    );
  }

  Future<void> test_not() {
    final code = _view('!provider.state.title.isEmpty');
    return assertInFile(
      file: 'form/form_view.dart',
      code: code,
      at: <String>['!provider.state.title.isEmpty'],
    );
  }

  Future<void> test_interpolation() {
    final code = _view(r"'${provider.state.count}'");
    return assertInFile(
      file: 'form/form_view.dart',
      code: code,
      at: <String>[r"'${provider.state.count}'"],
    );
  }

  Future<void> test_callOfTheView() {
    final code = '''
import 'form_provider.dart';

String label(int count) => count.toString();

Object read(FormProvider provider) => label(provider.state.count);
''';
    return assertInFile(
      file: 'form/form_view.dart',
      code: code,
      at: <String>['label(provider.state.count)'],
    );
  }

  Future<void> test_valueAsItIs() => assertInFile(
    file: 'form/form_view.dart',
    code: _view('provider.state.errorText'),
  );

  Future<void> test_callOfTheProvider() => assertInFile(
    file: 'form/form_view.dart',
    code: '''
import 'form_provider.dart';

void read(FormProvider provider) => provider.setTitle(provider.state.title);
''',
  );

  Future<void> test_computationWithoutTheState() => assertInFile(
    file: 'form/form_view.dart',
    code: '''
import 'form_provider.dart';

Object read(FormProvider provider, int count) => count > 2 ? 'Many' : 'Few';
''',
  );

  Future<void> test_throughALocalVariable() {
    const code = '''
import 'form_provider.dart';

Object read(FormProvider provider) {
  final state = provider.state;
  return state.count > 2;
}
''';
    return assertInFile(
      file: 'form/form_view.dart',
      code: code,
      at: <String>['state.count > 2'],
    );
  }

  Future<void> test_aWidgetGivenTheState() {
    const code = '''
import '../form_provider.dart';

final class CountTile {
  final FormState state;

  const CountTile({required this.state});

  Object build() => state.count > 2;
}
''';
    return assertInFile(
      file: 'form/widgets/count_tile.dart',
      code: code,
      at: <String>['state.count > 2'],
    );
  }

  Future<void> test_aMethodOfTheStateExtension() => assertInFile(
    file: 'form/form_view.dart',
    code: _view('provider.state.lineAt(0)'),
  );

  Future<void> test_aMethodOfAMixinOfTheProvider() {
    newFile('$testPackageLibPath/common/saving.dart', '''
mixin Saving {
  void save(String title) {}
}
''');
    newFile('$testPackageLibPath/list/list_provider.dart', '''
import 'package:fiber_app/fiber_app.dart';

import '../common/saving.dart';

final class ListState {
  String title = '';
}

final class ListProvider extends ProviderNotifier<ListState> with Saving {
  ListProvider() : super(ListState());
}
''');
    return assertInFile(
      file: 'list/list_view.dart',
      code: '''
import 'list_provider.dart';

void read(ListProvider provider) => provider.save(provider.state.title);
''',
    );
  }

  Future<void> test_aCallbackOfTheView() => assertInFile(
    file: 'form/form_view.dart',
    code: _view('() => provider.setTitle(provider.state.title)'),
  );

  Future<void> test_insideACallbackOfTheView() {
    final code = _view('() => provider.setTitle(\'\${provider.state.count}\')');
    return assertInFile(
      file: 'form/form_view.dart',
      code: code,
      at: <String>[r"'${provider.state.count}'"],
    );
  }

  Future<void> test_providerFile() =>
      assertInFile(file: 'form/form_provider.dart', code: _provider);
}
