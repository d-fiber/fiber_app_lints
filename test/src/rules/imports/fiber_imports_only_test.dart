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

import 'package:analyzer_testing/utilities/utilities.dart';
import 'package:fiber_app_lints/src/rules/imports/fiber_imports_only.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(FiberImportsOnlyTest);
  });

  group('FiberImportsOnly.isAllowed', () {
    test('lets the door, the theme libraries, the services and the own files through', () {
      // Act
      final allowed = <String>[
        'package:fiber_app/fiber_app.dart',
        'package:fiber_app/mobile.dart',
        'package:fiber_app/desktop.dart',
        'package:fiber_app/web.dart',
        'package:fiber_app/strings.dart',
        'package:fiber_app/theme/mobile.dart',
        'package:fiber_app/theme/desktop.dart',
        'package:fiber_app/theme/web.dart',
        'package:services/services.dart',
        'package:app/tasks/tasks_provider.dart',
        'tasks_provider.dart',
        'dart:async',
      ].map((uri) => FiberImportsOnly.isAllowed(uri: uri, own: 'app'));

      // Assert
      expect(allowed, everyElement(isTrue));
    });

    test('stops Flutter, the inner packages and the other libraries', () {
      // Act
      final allowed = <String>[
        'package:flutter/material.dart',
        'package:material_ui/material_ui.dart',
        'package:cupertino_ui/cupertino_ui.dart',
        'package:fiber_observable/fiber_observable.dart',
        'package:fiber_app_lints/main.dart',
        'package:fiber_app/testing.dart',
        'package:services/gen/services.g.dart',
        'dart:io',
        'dart:ui',
        'file:///flutter/packages/flutter/lib/material.dart',
        'https://fiber.dev/lib.dart',
      ].map((uri) => FiberImportsOnly.isAllowed(uri: uri, own: 'app'));

      // Assert
      expect(allowed, everyElement(isFalse));
    });
  });

  group('FiberImportsOnly.libraryToImport', () {
    test('names the entry library of the family once the file imports one', () {
      // Act
      final library = FiberImportsOnly.libraryToImport(
        family: 'mobile',
        imported: <String>['package:material_ui/material_ui.dart', 'package:fiber_app/web.dart'],
      );

      // Assert
      expect(library, 'package:fiber_app/mobile.dart');
    });

    test('names fiber_app.dart without an entry library, or without a known family', () {
      // Act
      final libraries = <String>[
        FiberImportsOnly.libraryToImport(family: 'mobile', imported: <String>['package:fiber_app/fiber_app.dart']),
        FiberImportsOnly.libraryToImport(family: null, imported: <String>['package:fiber_app/mobile.dart']),
        FiberImportsOnly.libraryToImport(family: 'Mobile', imported: <String>['package:fiber_app/mobile.dart']),
      ];

      // Assert
      expect(libraries, everyElement(FiberImportsOnly.fiberApp));
    });
  });
}

@reflectiveTest
final class FiberImportsOnlyTest extends AppRuleTest {
  @override
  void setUp() {
    rule = FiberImportsOnly();
    super.setUp();
    newPackage('fiber_app')
      ..addFile('lib/fiber_app.dart', "export 'src/state/provider.dart';\n\nfinal class AppRoot {}\n")
      ..addFile('lib/mobile.dart', "export 'src/state/provider.dart';\n\nfinal class App {}\n");
  }

  Future<void> test_throughTheEntryOfTheFamily() =>
      assertInFile(file: 'tasks/tasks_view.dart', code: "import 'package:fiber_app/mobile.dart';\n\nApp? app;\n");

  Future<void> test_theMessageNamesTheEntryOfTheFamily() async {
    // Arrange
    _madeFor('mobile');
    const code = '''
import 'package:fiber_app/mobile.dart';
import 'package:material_ui/material_ui.dart';

App? app;
Widget? view;
''';
    final written = newFile('$testPackageLibPath/tasks/tasks_view.dart', code);

    // Act
    final unit = await resolveFile(written.path);

    // Assert
    expect(unit.diagnostics.single.correctionMessage, contains("Import 'package:fiber_app/mobile.dart' instead."));
  }

  Future<void> test_theMessageNamesFiberAppBeforeFiberApp7() async {
    // Arrange
    _madeFor('mobile');
    const code = "import 'package:material_ui/material_ui.dart';\n\nWidget? view;\n";
    final written = newFile('$testPackageLibPath/tasks/tasks_view.dart', code);

    // Act
    final unit = await resolveFile(written.path);

    // Assert
    expect(unit.diagnostics.single.correctionMessage, contains("Import 'package:fiber_app/fiber_app.dart' instead."));
  }

  Future<void> test_throughTheDoor() {
    newFile('$testPackageLibPath/tasks/tasks_provider.dart', 'final class TasksProvider {}\n');
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: '''
import 'dart:async';

import 'package:fiber_app/fiber_app.dart';

import 'tasks_provider.dart';

AppRoot? app;
Completer<void>? done;
TasksProvider? provider;
''',
    );
  }

  Future<void> test_flutter() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
import 'package:flutter/material.dart';

Widget? view;
''',
    at: <String>["'package:flutter/material.dart'"],
  );

  Future<void> test_material() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
import 'package:material_ui/material_ui.dart';

Widget? view;
''',
    at: <String>["'package:material_ui/material_ui.dart'"],
  );

  Future<void> test_exportOfFlutter() => assertInFile(
    file: 'widgets.dart',
    code: "export 'package:flutter/material.dart';\n",
    at: <String>["'package:flutter/material.dart'"],
  );

  Future<void> test_aGeneratedFile() =>
      assertInFile(file: 'gen/app/strings.g.dart', code: "import 'package:flutter/material.dart';\n\nWidget? view;\n");

  Future<void> test_prefixesAndCombinators() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: '''
import 'package:fiber_app/fiber_app.dart' as fiber show AppRoot;
import 'dart:math' hide Random;

export 'package:fiber_app/fiber_app.dart' show AppRoot;

fiber.AppRoot? app;
double? pi2 = pi;
''',
  );

  Future<void> test_conditionalImport() {
    newFile('$testPackageLibPath/tasks/stub.dart', 'final class Stub {}\n');
    return assertInFile(
      file: 'tasks/tasks_view.dart',
      code: '''
import 'stub.dart'
    if (dart.library.io) 'dart:io'
    if (dart.library.js_interop) 'package:flutter/material.dart';

Object? stub = Stub;
''',
      at: <String>["'dart:io'", "'package:flutter/material.dart'"],
    );
  }

  Future<void> test_fileUri() => assertInFile(
    file: 'tasks/tasks_view.dart',
    code: "import 'file:///package/flutter/lib/material.dart';\n\nWidget? view;\n",
    at: <String>["'file:///package/flutter/lib/material.dart'"],
  );

  /// Writes a `pubspec.yaml` of an app made for [family].
  void _madeFor(String family) => newPubspecYamlFile(
    testPackageRootPath,
    '${pubspecYamlContent(name: 'test', dependencies: <String>['fiber_app'])}\nfiber:\n  family: $family\n',
  );
}
