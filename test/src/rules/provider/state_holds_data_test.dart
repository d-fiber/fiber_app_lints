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

import 'package:fiber_app_lints/src/rules/provider/state_holds_data.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(StateHoldsDataTest);
  });
}

@reflectiveTest
final class StateHoldsDataTest extends AppRuleTest {
  @override
  void setUp() {
    rule = StateHoldsData();
    super.setUp();
  }

  Future<void> test_notData() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class FormState {
  BuildContext? context;
  Stream<int>? counts;
  List<Future<int>> saves = <Future<int>>[];
  void Function()? onSave;
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());
}
''';
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>[
        'BuildContext? ^context^;',
        'Stream<int>? ^counts^;',
        'List<Future<int>> ^saves^ =',
        'void Function()? ^onSave^;',
      ],
    );
  }

  Future<void> test_dataOrAWidgetLeftToWidgetInProvider() => assertInFile(
    file: 'form/form_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

enum FormError { empty }

final class FormState {
  String title = '';
  int count = 0;
  FormError? error;
  List<String> tags = <String>[];
  TextEditingController titleField = TextEditingController();
  Text? label;
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());
}
''',
  );
  Future<void> test_notDataBehindATypeOrAName() {
    const code = '''
import 'dart:async';

import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

typedef Counts = Stream<int>;

typedef OnSave = void Function();

abstract class ScreenContext implements BuildContext {}

final class FormState<T extends Stream<int>> {
  Function? onTap;
  FutureOr<int>? total;
  (Stream<int>, int)? pair;
  ScreenContext? screen;
  Counts? counts;
  OnSave? onSave;
  T? child;
}

final class FormProvider extends ProviderNotifier<FormState<Counts>> {
  FormProvider() : super(FormState<Counts>());
}
''';
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>[
        'Function? ^onTap^;',
        '>? ^total^;',
        'int)? ^pair^;',
        'ScreenContext? ^screen^;',
        'Counts? ^counts^;',
        'OnSave? ^onSave^;',
        'T? ^child^;',
      ],
    );
  }

  Future<void> test_notDataInAMixinOfTheState() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';

mixin Saves {
  Future<void>? saving;
}

final class FormState with Saves {
  int count = 0;
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());
}
''';
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>['Future<void>? ^saving^;'],
    );
  }

  Future<void> test_typeParameterThatRefersToItself() => assertInFile(
    file: 'form/form_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

abstract class Ordered<T> {}

final class Rank implements Ordered<Rank> {}

final class FormState<T extends Ordered<T>> {
  T? value;
  Object? anything;
  static Stream<int>? shared;
}

final class FormProvider extends ProviderNotifier<FormState<Rank>> {
  FormProvider() : super(FormState<Rank>());
}
''',
  );

  Future<void> test_aCompleter() => assertInFile(
    file: 'form/form_provider.dart',
    code: '''
import 'dart:async';

import 'package:fiber_app/fiber_app.dart';

final class FormState {
  Completer<void>? saved;
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());
}
''',
    at: <String>['Completer<void>? ^saved^;'],
  );

  Future<void> test_aGeneratedFile() => assertInFile(
    file: 'form/form_provider.g.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';

final class FormState {
  Stream<int>? counts;
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());
}
''',
  );
}
