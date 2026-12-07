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

import 'package:fiber_app_lints/src/rules/provider/unused_provider_member.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnusedProviderMemberTest);
  });
}

@reflectiveTest
final class UnusedProviderMemberTest extends AppRuleTest {
  @override
  void setUp() {
    newFile('$testPackageLibPath/form/form_view.dart', '''
import 'form_provider.dart';

String read(FormProvider provider) {
  provider.save();
  return provider.state.titleText;
}
''');
    rule = UnusedProviderMember();
    super.setUp();
  }

  Future<void> test_everythingRead() => assertInFile(
    file: 'form/form_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {
  String _title = '';
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void save() => _clear();

  void _clear() => state._title = '';
}

extension FormStateExtension on FormState {
  String get titleText => _title;
}
''',
  );

  Future<void> test_readThroughTheParametersOfTheCallbacks() {
    newFile('$testPackageLibPath/form/form_view.dart', '''
import 'form_provider.dart';

Object build() => [
  ProviderBuilder<FormProvider>(
    select: (p) => [p.state.count],
    builder: (p) => p.state.titleText,
  ),
  Provider(builder: (context, form, child) => form.save),
  (FormProvider typed) => typed.reset(),
];
''');
    return assertInFile(
      file: 'form/form_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {
  String _title = '';

  int count = 0;
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void save() => state._title = '';

  void reset() {}
}

extension FormStateExtension on FormState {
  String get titleText => _title;
}
''',
    );
  }

  Future<void> test_publicReadByNoView() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {
  String title = '';
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void save() => state.title = '';

  void reset() {}
}

extension FormStateExtension on FormState {
  String get titleText => title;

  bool get isEmpty => title.isEmpty;
}
''';
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>['String ^title^ =', 'void ^reset^()', 'bool get ^isEmpty^'],
    );
  }

  Future<void> test_privateNeverRead() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {
  String _title = '';
  int _draft = 0;
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void save() {}

  void _unused() {}
}

extension on FormState {
  bool get isBlank => true;
}

extension FormStateExtension on FormState {
  String get titleText => _title;
}
''';
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>['int ^_draft^', 'void ^_unused^()', 'bool get ^isBlank^'],
    );
  }

  Future<void> test_overrideAndConstructor() => assertInFile(
    file: 'form/form_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {
  String _title;

  FormState({required this._title});
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState(title: ''));

  void save() {}

  @override
  String toString() => 'FormProvider';
}

extension FormStateExtension on FormState {
  String get titleText => _title;
}
''',
  );

  Future<void> test_privateNameOfTwoClasses() => assertInFile(
    file: 'form/form_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {
  String _title = '';
  int _draft = 0;
}

final class FormProvider extends ProviderNotifier<FormState> {
  final int _draft = 1;

  FormProvider() : super(FormState());

  void save() => state._title = _draft.toString();
}

extension FormStateExtension on FormState {
  String get titleText => _title;
}
''',
    at: <String>['int ^_draft^ = 0'],
  );

  Future<void> test_privateNamedInAString() => assertInFile(
    file: 'form/form_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {
  String _title = '';
  int _draft = 0;
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void save() => state._title = '_draft';
}

extension FormStateExtension on FormState {
  String get titleText => _title;
}
''',
    at: <String>['int ^_draft^ = 0'],
  );

  Future<void> test_privateReadInAPart() {
    newFile('$testPackageLibPath/form/form_save.dart', '''
part of 'form_provider.dart';

extension on FormProvider {
  void clear() => state._title = '';
}
''');
    return assertInFile(
      file: 'form/form_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

part 'form_save.dart';

final class FormState {
  String _title = '';
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void save() => clear();
}

extension FormStateExtension on FormState {
  String get titleText => 'title';
}
''',
    );
  }

  Future<void> test_readsTheViewWritesOtherwise() {
    newFile('$testPackageLibPath/form/form_view.dart', '''
import 'form_provider.dart';

String read(FormProvider provider) {
  provider
    ..save()
    ..reset();
  final state = provider.state;
  return state.titleText +
      provider.state
          .subtitle;
}

void clear(FormProvider? provider) => provider?.clear();

void undo(FormProvider? provider) => provider!.undo();

int limit() => FormProvider.maxLength;
''');
    return assertInFile(
      file: 'form/form_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {
  String title = '';
  String subtitle = '';
}

final class FormProvider extends ProviderNotifier<FormState> {
  static const int maxLength = 40;

  FormProvider() : super(FormState());

  void save() {}

  void reset() {}

  void clear() {}

  void undo() {}
}

extension FormStateExtension on FormState {
  String get titleText => title;
}
''',
      at: <String>['String ^title^ ='],
    );
  }

  Future<void> test_tearOffInTheView() {
    newFile('$testPackageLibPath/form/form_view.dart', '''
import 'form_provider.dart';

void Function() read(FormProvider provider) => provider.save;
''');
    return assertInFile(
      file: 'form/form_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void save() {}
}
''',
    );
  }

  Future<void> test_implementationWithoutOverride() => assertInFile(
    file: 'form/form_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

abstract interface class Resettable {
  void reset();
}

final class FormState {
  String _title = '';
}

final class FormProvider extends ProviderNotifier<FormState>
    implements Resettable {
  FormProvider() : super(FormState());

  void save() {}

  void reset() {}
}

extension FormStateExtension on FormState {
  String get titleText => _title;
}
''',
  );

  Future<void> test_readBySeveralViews() {
    newFile('$testPackageLibPath/form/form_sheet_view.dart', '''
import 'form_provider.dart';

void reset(FormProvider provider) => provider.reset();
''');
    return assertInFile(
      file: 'form/form_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {
  String _title = '';
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void save() {}

  void reset() {}
}

extension FormStateExtension on FormState {
  String get titleText => _title;
}
''',
    );
  }

  Future<void> test_readByAWidgetOrATestOnly() {
    newFile('$testPackageLibPath/form/widgets/form_reset.dart', '''
import '../form_provider.dart';

void reset(FormProvider provider) => provider.reset();
''');
    newFile('$testPackageRootPath/test/form_test.dart', '''
import 'package:test/form/form_provider.dart';

void main() => FormProvider().undo();
''');
    return assertInFile(
      file: 'form/form_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {
  String _title = '';
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void save() {}

  void reset() {}

  void undo() {}
}

extension FormStateExtension on FormState {
  String get titleText => _title;
}
''',
      at: <String>['void ^reset^()', 'void ^undo^()'],
    );
  }

  Future<void> test_viewWithSyntaxErrors() {
    newFile('$testPackageLibPath/form/form_view.dart', '''
import 'form_provider.dart';

String read(FormProvider provider) {
  provider.save(
  return provider.state.titleText
''');
    return assertInFile(
      file: 'form/form_provider.dart',
      code: '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {
  String _title = '';
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void save() {}
}

extension FormStateExtension on FormState {
  String get titleText => _title;
}
''',
    );
  }

  Future<void> test_anExtensionWithoutANameOnTheProvider() => assertInFile(
    file: 'form/form_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {
  String _title = '';
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void save() => state._title = _cleaned;
}

extension FormStateExtension on FormState {
  String get titleText => _title;
}

extension on FormProvider {
  String get _cleaned => '';

  void forgotten() {}
}
''',
    at: <String>['void ^forgotten^()'],
  );
}
