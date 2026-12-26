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

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/code/code_names.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';

/// The shape of a widget of a feature, to tell when two features hold the
/// same widget.
///
/// Two shapes are compared two ways:
///
/// - [code]: the text of the class, with every name the class declares
///   (the class, its fields, its parameters, its variables) and every
///   private name replaced by its rank. `labels.map((label) => ...)` and
///   `names.map((name) => ...)` are the same code;
/// - [calls]: the constructors the `build` method calls, each with the
///   chain of the constructors and named arguments above it, such as
///   `DecoratedBox/child:Padding/child:Row`. Two widgets that change
///   only a color, an icon or a text have the same calls.
///
/// ```dart
/// final shapes = WidgetShape.allOf(unit, feature: 'tasks', path: 'lib/src/features/tasks/widgets/a.dart');
/// shapes.first.isSameCode(other); // the same code, its names aside
/// shapes.first.similarityTo(other); // 1.0 for the same calls
/// ```
final class WidgetShape {
  /// The name of the class.
  final String name;

  /// The feature that holds it, such as `tasks/add_task`.
  final String feature;

  /// Its file, from the package.
  final String path;

  /// Its text with the names it declares replaced, or `null` when its
  /// `build` calls fewer than [minimumCodeCalls] constructors.
  final String? code;

  /// How many times each chain of constructors is called by `build`.
  final Map<String, int> calls;

  /// The number of constructors `build` calls.
  final int size;

  /// The fewest constructors a widget calls to be compared by its code.
  static const int minimumCodeCalls = 2;

  /// The fewest constructors a widget calls to be compared by its calls.
  static const int minimumCalls = 6;

  /// The share of calls two widgets have in common to be alike.
  static const double similar = 0.8;

  const WidgetShape._({
    required this.name,
    required this.feature,
    required this.path,
    required this.code,
    required this.calls,
    required this.size,
  });

  /// The shapes of the classes of [unit] that build a widget: a `build`
  /// method, in a `StatelessWidget` or the `State` of a widget.
  static List<WidgetShape> allOf({required CompilationUnit unit, required String feature, required String path}) =>
      <WidgetShape>[
        for (final declaration in unit.declarations.whereType<ClassDeclaration>())
          ?_of(declaration: declaration, feature: feature, path: path),
      ];

  /// The feature of the file at [path], from the package, when it is in a
  /// `widgets/` folder of a feature, such as `tasks/add_task` for
  /// `lib/src/features/tasks/add_task/widgets/row.dart`, or `null`.
  static String? featureOf(String path) {
    const start = '${FeatureFolder.features}/';
    const folder = '/${FeatureFolder.widgets}/';
    if (!path.startsWith(start) || path.endsWith('.g.dart')) return null;
    final at = path.indexOf(folder, start.length);
    return at < 0 ? null : path.substring(start.length, at);
  }

  /// Whether [other] has the same code.
  bool isSameCode(WidgetShape other) => code != null && code == other.code;

  /// The share of calls [other] has in common, from 0 to 1, or 0 when one
  /// of them calls too few constructors or starts with another one.
  double similarityTo(WidgetShape other) {
    if (size < minimumCalls || other.size < minimumCalls) return 0;
    var common = 0;
    var all = 0;
    for (final chain in <String>{...calls.keys, ...other.calls.keys}) {
      final mine = calls[chain] ?? 0;
      final theirs = other.calls[chain] ?? 0;
      common += mine < theirs ? mine : theirs;
      all += mine > theirs ? mine : theirs;
    }
    return all == 0 ? 0 : common / all;
  }

  static WidgetShape? _of({required ClassDeclaration declaration, required String feature, required String path}) {
    final build = declaration.body.members
        .whereType<MethodDeclaration>()
        .where((method) => method.name.lexeme == 'build')
        .firstOrNull;
    if (build == null) return null;
    final calls = _Calls();
    build.body.accept(calls);
    final size = calls.chains.values.fold(0, (sum, count) => sum + count);
    return WidgetShape._(
      name: declaration.namePart.typeName.lexeme,
      feature: feature,
      path: path,
      code: size < minimumCodeCalls ? null : _codeOf(declaration),
      calls: calls.chains,
      size: size,
    );
  }

  static String _codeOf(ClassDeclaration declaration) {
    final names = _DeclaredNames();
    declaration.accept(names);
    final ranks = <String, int>{};
    final words = <String>[];
    final end = declaration.endToken;
    for (Token? token = declaration.namePart.typeName; token != null; token = token.next) {
      final lexeme = token.lexeme;
      final isLabel =
          token.next?.type == TokenType.COLON &&
          (token.previous?.type == TokenType.OPEN_PAREN || token.previous?.type == TokenType.COMMA);
      if (token.isIdentifier && !isLabel && (names.names.contains(lexeme) || lexeme.startsWith('_'))) {
        words.add('#${ranks.putIfAbsent(lexeme, () => ranks.length)}');
      } else {
        words.add(lexeme);
      }
      if (token == end) break;
    }
    return words.join(' ');
  }
}

/// The names a class declares.
final class _DeclaredNames extends RecursiveAstVisitor<void> {
  final Set<String> names = <String>{};

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    names.add(node.namePart.typeName.lexeme);
    super.visitClassDeclaration(node);
  }

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    names.add(node.name.lexeme);
    super.visitVariableDeclaration(node);
  }

  @override
  void visitRegularFormalParameter(RegularFormalParameter node) {
    final name = node.name;
    if (name != null) names.add(name.lexeme);
    super.visitRegularFormalParameter(node);
  }

  @override
  void visitFieldFormalParameter(FieldFormalParameter node) {
    names.add(node.name.lexeme);
    super.visitFieldFormalParameter(node);
  }

  @override
  void visitDeclaredIdentifier(DeclaredIdentifier node) {
    names.add(node.name.lexeme);
    super.visitDeclaredIdentifier(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    names.add(node.name.lexeme);
    super.visitFunctionDeclaration(node);
  }
}

/// The chains of constructors a `build` calls.
final class _Calls extends RecursiveAstVisitor<void> {
  final Map<String, int> chains = <String, int>{};
  final List<_Call> _stack = <_Call>[];

  /// A file read without its types gives `const Gap.small()` the prefix
  /// `Gap` and the type `small`: the class is then the prefix.
  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final named = node.constructorName.type;
    final prefix = named.importPrefix?.name.lexeme;
    final name = named.name.lexeme;
    final type = prefix != null && _isTypeName(prefix) && !_isTypeName(name) ? prefix : name;
    _enter(node: node, type: type, visit: () => super.visitInstanceCreationExpression(node));
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final type = _typeOf(node);
    if (type == null) {
      super.visitMethodInvocation(node);
    } else {
      _enter(node: node, type: type, visit: () => super.visitMethodInvocation(node));
    }
  }

  /// The class whose constructor [node] calls without `new` or `const`,
  /// as `Padding(...)` or `Icon.close(...)`, or `null`.
  static String? _typeOf(MethodInvocation node) {
    final name = node.methodName.name;
    final target = node.target;
    if (target == null) return _isTypeName(name) ? name : null;
    if (target is SimpleIdentifier && _isTypeName(target.name) && !_isTypeName(name)) return target.name;
    return null;
  }

  static bool _isTypeName(String name) {
    final first = name.startsWith('_') ? name.substring(1) : name;
    return first.isNotEmpty && first[0].toUpperCase() == first[0] && first[0].toLowerCase() != first[0];
  }

  void _enter({required AstNode node, required String type, required void Function() visit}) {
    final parent = _stack.lastOrNull;
    String? label;
    for (var current = node.parent; current != null && current != parent?.node; current = current.parent) {
      if (current is NamedArgument) {
        label = current.name.lexeme;
        break;
      }
    }
    final chain = '${parent?.chain ?? ''}/${label == null ? '' : '$label:'}$type';
    chains[chain] = (chains[chain] ?? 0) + 1;
    _stack.add(_Call(node: node, chain: chain));
    visit();
    _stack.removeLast();
  }
}

/// A constructor call being visited, with its chain.
final class _Call {
  final AstNode node;
  final String chain;

  const _Call({required this.node, required this.chain});
}

/// The widgets of the features of an app, read again only when one of
/// their files changes.
///
/// ```dart
/// FeatureWidgets.of(package).shapes; // every widget of every widgets/ folder
/// ```
final class FeatureWidgets {
  /// The shapes of the widgets of every `widgets/` folder of the features.
  final List<WidgetShape> shapes;
  static final Map<String, _Read> _cache = <String, _Read>{};

  const FeatureWidgets._(this.shapes);

  /// The widgets of the features of [package].
  factory FeatureWidgets.of(Folder package) {
    final context = package.provider.pathContext;
    final root = package.provider.getFolder(
      context.joinAll(<String>[package.path, ...FeatureFolder.features.split('/')]),
    );
    final files = <File, String>{
      if (root.exists)
        for (final file in FeatureFolder.dartFilesOf(root))
          if (WidgetShape.featureOf(_relative(package: package, file: file)) != null)
            file: _relative(package: package, file: file),
    };
    final stamps = files.keys.map((file) => '${file.path}@${_stampOf(file)}').toList();
    final key = '${identityHashCode(package.provider)}:${package.path}';
    final cached = _cache[key];
    if (cached != null && _same(first: cached.stamps, second: stamps)) return cached.widgets;
    final shapes = <WidgetShape>[];
    for (final MapEntry(key: file, value: path) in files.entries) {
      final code = CodeNames.read(file);
      final feature = WidgetShape.featureOf(path);
      if (code == null || feature == null) continue;
      final unit = parseString(content: code, throwIfDiagnostics: false).unit;
      shapes.addAll(WidgetShape.allOf(unit: unit, feature: feature, path: path));
    }
    final widgets = FeatureWidgets._(shapes);
    _cache[key] = _Read(stamps: stamps, widgets: widgets);
    return widgets;
  }

  static String _relative({required Folder package, required File file}) {
    final context = package.provider.pathContext;
    return context.split(context.relative(file.path, from: package.path)).join('/');
  }

  static int _stampOf(File file) {
    try {
      return file.modificationStamp;
    } on FileSystemException {
      return -1;
    }
  }

  static bool _same({required List<String> first, required List<String> second}) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) return false;
    }
    return true;
  }
}

/// The widgets of a package, and the state of the files they were read
/// from.
final class _Read {
  final List<String> stamps;
  final FeatureWidgets widgets;

  const _Read({required this.stamps, required this.widgets});
}
