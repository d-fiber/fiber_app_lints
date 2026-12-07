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

import 'package:fiber_app_lints/src/rules/provider/controller_disposed_by_provider.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ControllerDisposedByProviderTest);
  });
}

@reflectiveTest
final class ControllerDisposedByProviderTest extends AppRuleTest {
  @override
  void setUp() {
    rule = ControllerDisposedByProvider();
    super.setUp();
  }

  String _provider(String dispose) =>
      """
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class FormState {
  TextEditingController title = TextEditingController();
  FocusNode focus = FocusNode();
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void dispose() {
$dispose  }
}
""";

  Future<void> test_allDisposed() => assertInFile(
    file: 'form/form_provider.dart',
    code: _provider('    state.title.dispose();\n    state.focus.dispose();\n'),
  );

  Future<void> test_oneForgotten() {
    final code = _provider('    state.title.dispose();\n');
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>['FocusNode ^focus^ ='],
    );
  }

  Future<void> test_disposedThroughThis() => assertInFile(
    file: 'form/form_provider.dart',
    code: _provider(
      '    this.state.title.dispose();\n    (state.focus).dispose();\n',
    ),
  );

  Future<void> test_disposedByAHelper() => assertInFile(
    file: 'form/form_provider.dart',
    code: """
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class FormState {
  TextEditingController title = TextEditingController();
  FocusNode focus = FocusNode();
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void dispose() {
    _disposeFields();
    state.release();
  }

  void _disposeFields() => state.title.dispose();
}

extension on FormState {
  void release() => focus.dispose();
}
""",
  );

  Future<void> test_helperThatDisposesNothing() {
    const code = """
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class FormState {
  TextEditingController title = TextEditingController();
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void dispose() => _clear();

  void _clear() {
    state.title.clear();
    _clear();
  }
}

extension on TextEditingController {
  void clear() {}
}
""";
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>['TextEditingController ^title^ ='],
    );
  }

  Future<void> test_nullableAndLate() => assertInFile(
    file: 'form/form_provider.dart',
    code: """
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class FormState {
  TextEditingController? title;
  late final FocusNode focus = FocusNode();
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void dispose() {
    state.title?.dispose();
    state.focus.dispose();
  }
}
""",
  );

  Future<void> test_controllersInACollection() {
    const code = """
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class FormState {
  List<TextEditingController> fields = <TextEditingController>[];
  Map<String, FocusNode> focuses = <String, FocusNode>{};
  List<ScrollController> scrolls = <ScrollController>[];
  List<TextEditingController> forgotten = <TextEditingController>[];
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());

  void dispose() {
    for (final field in state.fields) {
      field.dispose();
    }
    state.focuses.values.forEach((focus) => focus.dispose());
    state.scrolls.first.dispose();
    state.forgotten.clear();
  }
}
""";
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>['> ^forgotten^ ='],
    );
  }

  Future<void> test_controllerOfAMixinOfTheState() {
    const code = """
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

mixin FormFields {
  final TextEditingController title = TextEditingController();
}

final class FormState with FormFields {
  int count = 0;
}

final class FormProvider extends ProviderNotifier<FormState> {
  FormProvider() : super(FormState());
}
""";
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>['TextEditingController ^title^ ='],
    );
  }

  Future<void> test_aControllerOfTheProvider() {
    const code = '''
import 'package:fiber_app/fiber_app.dart';
import 'package:flutter/widgets.dart';

final class FormState {
  int count = 0;
}

final class FormProvider extends ProviderNotifier<FormState> {
  final ScrollController _scroll = ScrollController();

  final FocusNode _focus = FocusNode();

  FormProvider() : super(FormState());

  void dispose() {
    _focus.dispose();
  }
}
''';
    return assertInFile(
      file: 'form/form_provider.dart',
      code: code,
      at: <String>['ScrollController ^_scroll^'],
    );
  }
}
