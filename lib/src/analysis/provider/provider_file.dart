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
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_app_lints/src/analysis/types/provider_declarations.dart';
import 'package:path/path.dart' as p;

/// A class of a file that extends `ProviderNotifier`, with its state.
final class ProviderDeclaration {
  /// The class of the provider.
  final ClassDeclaration declaration;

  /// The state the provider holds, the type given to `ProviderNotifier`.
  final InterfaceType state;

  /// Where the state is written in `extends ProviderNotifier<...>`, or the
  /// name of the provider when the state is not written there.
  final int stateOffset;

  /// The length of the state at [stateOffset].
  final int stateLength;

  /// The provider [declaration], whose state is [state].
  const ProviderDeclaration({
    required this.declaration,
    required this.state,
    required this.stateOffset,
    required this.stateLength,
  });

  /// The name of the provider.
  String get name => declaration.namePart.typeName.lexeme;

  /// The name of the state.
  String get stateName => state.element.name ?? '';

  /// The declaration of the state in [unit], or `null` when the state is
  /// declared in another file.
  ClassDeclaration? stateIn(CompilationUnit unit) {
    for (final member in unit.declarations) {
      if (member is ClassDeclaration &&
          member.declaredFragment?.element == state.element) {
        return member;
      }
    }
    return null;
  }
}

/// The providers of a file, and the names its file gives them.
///
/// A file `counter_provider.dart` holds `CounterProvider` and its state
/// `CounterState`.
final class ProviderFile {
  /// The end of the name of the file of a provider.
  static const String suffix = '_provider.dart';

  const ProviderFile._();

  /// The providers declared in [unit], abstract classes left out.
  static List<ProviderDeclaration> providersOf(CompilationUnit unit) =>
      <ProviderDeclaration>[
        for (final member in unit.declarations)
          if (member is ClassDeclaration && member.abstractKeyword == null)
            ?_providerOf(member),
      ];

  /// The name of the provider of the file at [path], such as
  /// `CounterProvider` for `counter_provider.dart`, or `null` when the name
  /// of the file does not end with [suffix].
  static String? providerNameOf(String path) {
    final base = _baseOf(path);
    return base == null ? null : '${base}Provider';
  }

  /// The name of the state of the file at [path], such as `CounterState`
  /// for `counter_provider.dart`.
  static String? stateNameOf(String path) {
    final base = _baseOf(path);
    return base == null ? null : '${base}State';
  }

  /// The file of a provider named [name]: `counter_provider.dart` for
  /// `CounterProvider`, `CounterViewModel` or `Counter`.
  static String fileNameOf(String name) {
    final base = name.replaceFirst(RegExp(r'(Provider|ViewModel)$'), '');
    final snake = base.replaceAllMapped(
      RegExp('(?<=[a-z0-9])([A-Z])'),
      (match) => '_${match[1]}',
    );
    return '${snake.toLowerCase()}$suffix';
  }

  /// Whether [element] is a provider of the app: a class that extends
  /// `ProviderNotifier`, declared by the app.
  static bool isProvider(Element element) =>
      element is ClassElement &&
      !isFramework(element) &&
      element.allSupertypes.any(
        (type) =>
            type.element.name == 'ProviderNotifier' &&
            isFramework(type.element),
      );

  /// Whether [element] is declared by the SDK, Flutter or `provider`, and
  /// not by the app.
  ///
  /// The rules judge the classes of the app. Those of the framework are
  /// trusted: their value types are immutable, and their own members, such
  /// as `hasListeners`, are not a state the app chose to show.
  static bool isFramework(Element element) {
    final uri = element.library?.uri.toString() ?? '';
    return uri.startsWith('dart:') ||
        uri.startsWith('package:flutter/') ||
        uri.startsWith(providerLibraryPrefix);
  }

  static String? _baseOf(String path) {
    final name = p.basename(path);
    if (!name.endsWith(suffix)) return null;
    return name
        .substring(0, name.length - suffix.length)
        .split('_')
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join();
  }

  static ProviderDeclaration? _providerOf(ClassDeclaration declaration) {
    final element = declaration.declaredFragment?.element;
    if (element == null) return null;
    for (final type in element.allSupertypes) {
      if (type.element.name == 'ProviderNotifier' &&
          isFramework(type.element) &&
          type.typeArguments.isNotEmpty) {
        final state = type.typeArguments.first;
        if (state is! InterfaceType) return null;
        final written =
            declaration.extendsClause?.superclass.typeArguments?.arguments;
        final name = declaration.namePart.typeName;
        final at = written == null || written.isEmpty ? null : written.first;
        return ProviderDeclaration(
          declaration: declaration,
          state: state,
          stateOffset: at?.offset ?? name.offset,
          stateLength: at?.length ?? name.length,
        );
      }
    }
    return null;
  }
}
