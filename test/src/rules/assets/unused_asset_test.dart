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

import 'dart:io';

import 'package:fiber_app_lints/src/assets/tree/model/asset_member.dart';
import 'package:fiber_app_lints/src/assets/tree/reading/asset_tree_reader.dart';
import 'package:fiber_app_lints/src/rules/assets/unused_asset.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../../../support/app_rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UnusedAssetTest);
  });
}

@reflectiveTest
final class UnusedAssetTest extends AppRuleTest {
  static const String _main = 'final class App {}\n';
  static final AssetFolder? Function(String package) _readTree =
      UnusedAsset.readTree;
  late Directory _project;

  @override
  void setUp() {
    rule = UnusedAsset();
    _project = Directory.systemTemp.createTempSync('unused_asset_');
    UnusedAsset.readTree = (_) =>
        readAssetTree(project: _project.path, root: 'assets');
    super.setUp();
  }

  @override
  Future<void> tearDown() async {
    UnusedAsset.readTree = _readTree;
    _project.deleteSync(recursive: true);
    await super.tearDown();
  }

  void _assets(List<String> paths) {
    for (final path in paths) {
      File('${_project.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync('x');
    }
  }

  void _view(String code) =>
      newFile('$testPackageLibPath/src/features/tasks/tasks_view.dart', code);

  Future<void> test_anAssetNoFileReads() {
    _assets(<String>['assets/images/logo.png', 'assets/images/old.png']);
    _view('final logo = Assets.images.logo;\n');
    return assertInFile(
      file: 'main.dart',
      code: _main,
      at: <String>['^final class App {}^'],
    );
  }

  Future<void> test_everyAssetRead() {
    _assets(<String>['assets/images/logo.png', 'assets/icons/home.svg']);
    _view(
      "final logo = Assets.images.logo;\nconst home = 'assets/icons/home.svg';\n",
    );
    return assertInFile(file: 'main.dart', code: _main);
  }

  Future<void> test_aFolderReadAsAWhole() {
    _assets(<String>['assets/flags/fr.png', 'assets/flags/en.png']);
    _view('final flags = Assets.flags;\n');
    return assertInFile(file: 'main.dart', code: _main);
  }

  Future<void> test_aPathBuiltWithAValue() {
    _assets(<String>['assets/flags/fr.png', 'assets/flags/en.png']);
    _view("String flag(String code) => 'assets/flags/\$code.png';\n");
    return assertInFile(file: 'main.dart', code: _main);
  }

  Future<void> test_theGeneratedFileIsNotAUse() {
    _assets(<String>['assets/images/logo.png']);
    newFile(
      '$testPackageLibPath/gen/assets.g.dart',
      "String get logo => 'assets/images/logo.png';\n",
    );
    return assertInFile(
      file: 'main.dart',
      code: _main,
      at: <String>['^final class App {}^'],
    );
  }

  Future<void> test_namedOnlyInAComment() {
    _assets(<String>['assets/images/logo.png']);
    _view('// Assets.images.logo is gone.\nfinal int count = 0;\n');
    return assertInFile(
      file: 'main.dart',
      code: _main,
      at: <String>['^final class App {}^'],
    );
  }

  Future<void> test_onlyOnMain() {
    _assets(<String>['assets/images/old.png']);
    return assertInFile(
      file: 'src/features/tasks/tasks_view.dart',
      code: _main,
    );
  }

  Future<void> test_noAssetsFolder() {
    UnusedAsset.readTree = (_) => null;
    return assertInFile(file: 'main.dart', code: _main);
  }
}
