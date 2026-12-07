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

import 'package:fiber_app_lints/src/rules/provider/context_in_provider_field.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ContextInProviderFieldTest);
  });
}

@reflectiveTest
final class ContextInProviderFieldTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ContextInProviderField();
    super.setUp();
  }

  Future<void> test_keptContext() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class FormState {}

final class FormProvider extends ProviderNotifier<FormState> {
  BuildContext? _context;

  FormProvider() : super(FormState());

  void open(BuildContext context) => _context = context;
}
''';
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>['BuildContext? ^_context^;'],
    );
  }

  Future<void> test_contextAsParameter() => assertInFile(
    file: 'form/form_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class FormState {}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  bool open(BuildContext context) => context == context;
}
''',
  );
  Future<void> test_contextInsideATypeOrAFunction() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class FormState {}

final class FormProvider extends ProviderNotifier<FormState> {
  final List<BuildContext> _contexts = <BuildContext>[];
  late BuildContext _late;
  static BuildContext? _shared;
  BuildContext Function()? _contextOf;
  (BuildContext, int)? _pair;

  FormProvider() : super(FormState());
}
''';
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>[
        '> ^_contexts^ =',
        'BuildContext ^_late^;',
        'BuildContext? ^_shared^;',
        '()? ^_contextOf^;',
        'int)? ^_pair^;',
      ],
    );
  }

  Future<void> test_subtypeOfContext() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

abstract class ScreenContext implements BuildContext {}

final class FormState {}

final class FormProvider extends ProviderNotifier<FormState> {
  ScreenContext? _context;

  FormProvider() : super(FormState());
}
''';
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>['ScreenContext? ^_context^;'],
    );
  }

  Future<void> test_contextInAMixinOrABaseProvider() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class FormState {}

mixin ContextKeeper {
  BuildContext? kept;
}

abstract class BaseProvider<S> extends ProviderNotifier<S> {
  BuildContext? based;

  BaseProvider(super.state);
}

final class FormProvider extends BaseProvider<FormState> with ContextKeeper {
  FormProvider() : super(FormState());
}
''';
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>['BuildContext? ^kept^;', 'BuildContext? ^based^;'],
    );
  }

  Future<void> test_callbackThatTakesAContext() => assertInFile(
    file: 'form/form_provider.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class FormState {}

mixin Unrelated {
  BuildContext? kept;
}

final class FormProvider extends ProviderNotifier<FormState> {
  void Function(BuildContext context)? _onOpen;

  FormProvider() : super(FormState());

  void open(BuildContext context) => _onOpen?.call(context);
}
''',
  );
}
