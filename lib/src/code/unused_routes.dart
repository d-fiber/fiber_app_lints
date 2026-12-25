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

import 'package:analyzer/dart/ast/ast.dart';
import 'package:fiber_app_lints/src/analysis/code/generated_file.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';
import 'package:fiber_app_lints/src/analysis/view/view_route.dart';
import 'package:fiber_app_lints/src/code/app_unit.dart';
import 'package:fiber_app_lints/src/code/unused_code_kind.dart';
import 'package:fiber_app_lints/src/code/unused_declaration.dart';
import 'package:fiber_app_lints/src/code/unused_finder.dart';
import 'package:fiber_app_lints/src/rules/feature/navigator_view_annotation.dart';
import 'package:path/path.dart' as p;

/// The views whose route no file opens.
final class UnusedRoutes extends UnusedFinder {
  /// The finder of the files of [app].
  const UnusedRoutes(super.app);

  @override
  List<UnusedDeclaration> findIn(AppUnit unit) {
    final path = unit.path;
    if (!p.posix.isWithin(FeatureFolder.features, path) || !ViewFile.isView(path)) {
      return const <UnusedDeclaration>[];
    }
    final view = ViewFile.viewNameOf(path);
    final unused = <UnusedDeclaration>[];
    for (final declaration in unit.result.unit.declarations.whereType<ClassDeclaration>()) {
      final name = declaration.namePart.typeName;
      if (name.lexeme != view) continue;
      final annotation = declaration.metadata.where(NavigatorViewAnnotation.isNavigatorView).firstOrNull;
      final arguments = annotation?.arguments?.arguments;
      final routeName = arguments == null || _isInitial(arguments) ? null : _nameIn(arguments);
      if (routeName == null) continue;
      final route = ViewRoute.of(path: path, name: routeName);
      final isOpened = app.units.any(
        (other) => other.path != path && !isGeneratedPath(other.path) && route.isOpenedIn(other.result.content),
      );
      if (isOpened) continue;
      unused.add(
        UnusedDeclaration(
          kind: UnusedCodeKind.route,
          path: path,
          line: unit.lineOf(name.offset),
          name: name.lexeme,
          detail: route.written,
        ),
      );
    }
    return unused;
  }

  /// Whether [arguments] hold `isInitial: true`.
  static bool _isInitial(NodeList<Argument> arguments) => arguments.any(
    (argument) =>
        argument is NamedArgument &&
        argument.name.lexeme == 'isInitial' &&
        argument.argumentExpression is BooleanLiteral &&
        (argument.argumentExpression as BooleanLiteral).value,
  );

  /// The text of `name:` in [arguments].
  static String? _nameIn(NodeList<Argument> arguments) {
    for (final argument in arguments) {
      if (argument is NamedArgument && argument.name.lexeme == 'name') {
        final value = argument.argumentExpression;
        if (value is SimpleStringLiteral) return value.value;
      }
    }
    return null;
  }
}
