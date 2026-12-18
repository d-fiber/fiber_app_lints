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
import 'package:analyzer/dart/element/element.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';

/// The groups of log messages of a file: the classes annotated with
/// `@Log`, and where they belong in the file of a provider.
///
/// A provider writes the logs of its screen, so its group sits in its
/// file, above its state, and is read before the state and the provider
/// that use it:
///
/// ```dart
/// part '../../../gen/log/settings/settings_provider.g.dart';
///
/// @Log(tag: 'settings')
/// abstract final class SettingsLogs { ... }
///
/// final class SettingsState { ... }
///
/// final class SettingsProvider extends ProviderNotifier<SettingsState> { ... }
/// ```
final class LogGroups {
  /// The name of the annotation of a group, exported by `fiber_app`.
  static const String annotation = 'Log';

  /// The name of the annotation of a group up to fiber_log 1, still read in
  /// a project that has not moved to fiber_log 2.
  static const String legacyAnnotation = 'LogMessages';

  const LogGroups._();

  /// The classes of [unit] annotated with `@Log`, in the order of the file.
  static List<ClassDeclaration> of(CompilationUnit unit) => <ClassDeclaration>[
    for (final member in unit.declarations)
      if (member is ClassDeclaration && member.metadata.any(isGroup)) member,
  ];

  /// Whether [meta] is `@Log`, or the `@LogMessages` of fiber_log 1, also
  /// when written through an import prefix.
  static bool isGroup(Annotation meta) {
    final element = meta.element;
    final type = switch (element) {
      ConstructorElement(:final enclosingElement) => enclosingElement.name,
      _ => null,
    };
    final written = switch (meta.name) {
      PrefixedIdentifier(:final identifier) => identifier.name,
      final Identifier identifier => identifier.name,
    };
    final name = type ?? written;
    return name == annotation || name == legacyAnnotation;
  }

  /// The annotation a new group of [unit] is written with: `Log`, or
  /// `LogMessages` when the file sees the annotation of fiber_log 1 and not
  /// the one of fiber_log 2.
  static String annotationOf(CompilationUnit unit) {
    final fragment = unit.declaredFragment;
    if (fragment == null) return annotation;
    final current = fragment.scope.lookup(annotation).getter;
    if (current is ClassElement && current.constructors.any((constructor) => constructor.isConst)) {
      return annotation;
    }
    final legacy = fragment.scope.lookup(legacyAnnotation).getter;
    return legacy is ClassElement ? legacyAnnotation : annotation;
  }

  /// The first state or provider declared in [unit], which the group of
  /// log messages of the file goes above, or `null` when [unit] declares
  /// no provider.
  static ClassDeclaration? anchorOf(CompilationUnit unit) {
    ClassDeclaration? anchor;
    for (final provider in ProviderFile.providersOf(unit)) {
      for (final declaration in <ClassDeclaration>[?provider.stateIn(unit), provider.declaration]) {
        if (anchor == null || declaration.offset < anchor.offset) {
          anchor = declaration;
        }
      }
    }
    return anchor;
  }

  /// The first group of [unit] when it sits below [anchorOf], which the
  /// quick fix moves above it, or `null` when it is in place. The groups
  /// after the first one are not moved: their messages go into the first
  /// one.
  static ClassDeclaration? misplacedIn(CompilationUnit unit) {
    final anchor = anchorOf(unit);
    final first = of(unit).firstOrNull;
    if (anchor == null || first == null || first.offset < anchor.offset) {
      return null;
    }
    return first;
  }
}
