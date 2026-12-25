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

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:fiber_app_lints/src/analysis/code/generated_file.dart';
import 'package:fiber_app_lints/src/analysis/code/top_constants.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/provider/declared_member.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/analysis/provider/view_reads.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';
import 'package:fiber_app_lints/src/analysis/view/view_route.dart';
import 'package:fiber_app_lints/src/code/code_change.dart';
import 'package:fiber_app_lints/src/code/unused_code_kind.dart';
import 'package:fiber_app_lints/src/code/unused_declaration.dart';
import 'package:fiber_app_lints/src/fixes/text/removed_lines.dart';
import 'package:fiber_app_lints/src/rules/feature/navigator_view_annotation.dart';
import 'package:path/path.dart' as p;

/// The declarations of an app that nothing uses, found on the resolved
/// code of the whole app: the views no file opens, the providers no view
/// creates, the public members of a provider no view reads, the widgets of
/// `widgets/` no screen builds, and the public constants of the screens
/// that no code, or only their own file, reads.
///
/// `fiber code unused` lists them and `fiber code clean` removes those it
/// can remove safely. They are not lint rules: a rule runs again only on
/// the file that changed, so a widget built for the first time in a view
/// would stay reported on its own file in the editor.
///
/// A use is a name the analyzer resolves to the declaration, in another
/// file of `lib/`, and of `test/` too with `includeTest`: a call, a type,
/// a tear-off. A name in a comment or in the text of a string is not a
/// use, and a file another one exports is used whole.
///
/// ```dart
/// final unused = await UnusedCode.find(package: '/path/to/app');
/// unused.first.listed; // lib/src/features/tasks/widgets/task_badge.dart:31 TaskBadge: a widget no screen builds
/// ```
final class UnusedCode {
  /// The root of the app, absolute.
  final String root;

  /// Whether the files of `test/` count as users.
  final bool isTestIncluded;

  const UnusedCode._({required this.root, required this.isTestIncluded});

  /// The declarations of the app at [package] nothing uses, read by the
  /// files of `lib/`, and of `test/` too with [includeTest], in the order
  /// of their files and lines.
  static Future<List<UnusedDeclaration>> find({required String package, bool includeTest = false}) =>
      UnusedCode._(root: p.normalize(p.absolute(package)), isTestIncluded: includeTest)._find();

  Future<List<UnusedDeclaration>> _find() async {
    final collection = AnalysisContextCollection(includedPaths: <String>[root]);
    final context = collection.contextFor(root);
    final units = <_Unit>[];
    for (final folder in <String>['lib', if (isTestIncluded) 'test']) {
      final directory = Directory(p.join(root, folder));
      if (!directory.existsSync()) continue;
      final paths = <String>[
        for (final entity in directory.listSync(recursive: true, followLinks: false))
          if (entity is File && entity.path.endsWith('.dart')) p.normalize(entity.path),
      ]..sort();
      for (final path in paths) {
        final result = await context.currentSession.getResolvedUnit(path);
        if (result is ResolvedUnitResult) units.add(_Unit(result: result, root: root));
      }
    }
    await collection.dispose();
    final app = _App(units: units, root: root);
    final unused = <UnusedDeclaration>[
      for (final unit in app.lib) ...app.routesOf(unit),
      for (final unit in app.lib) ...app.providersOf(unit),
      for (final unit in app.lib) ...app.providerMembersOf(unit),
      for (final unit in app.lib) ...app.widgetsOf(unit),
      for (final unit in app.lib) ...app.constantsOf(unit),
    ];
    return unused..sort((first, second) {
      final byPath = first.path.compareTo(second.path);
      return byPath != 0 ? byPath : first.line.compareTo(second.line);
    });
  }
}

/// A resolved file of the app, with the declarations its code names.
final class _Unit {
  /// The file as the analyzer resolved it.
  final ResolvedUnitResult result;

  /// Its path from the root of the app, with `/`.
  final String path;

  /// The path of its library, the file that holds its `part` directives.
  final String library;

  /// The keys of the declarations its code names.
  final Set<String> names;

  _Unit({required this.result, required String root})
    : path = inPackage(path: result.path, root: root),
      library = inPackage(path: result.libraryElement.firstFragment.source.fullName, root: root),
      names = (_Names()..read(result.unit)).keys;

  /// Whether it is a file of `test/`.
  bool get isTest => path.startsWith('test/');

  /// The line of [offset], from 1.
  int lineOf(int offset) => result.lineInfo.getLocation(offset).lineNumber;

  /// The path [path] from [root], with `/`.
  static String inPackage({required String path, required String root}) =>
      p.posix.joinAll(p.split(p.relative(path, from: root)));
}

/// The files of an app, and what each kind of declaration needs to know
/// about the others.
final class _App {
  /// Every file read.
  final List<_Unit> units;

  /// The files of `lib/` that are not generated.
  final List<_Unit> lib;

  /// The libraries another library of `lib/` exports.
  final List<String> exported;

  _App({required this.units, required String root})
    : lib = <_Unit>[
        for (final unit in units)
          if (!unit.isTest && !isGeneratedPath(unit.path)) unit,
      ],
      exported = _exportedBy(units: units, root: root);

  /// The view of [unit] when no file opens its route.
  List<UnusedDeclaration> routesOf(_Unit unit) {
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
      final isOpened = units.any(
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

  /// The providers of [unit] no view creates.
  List<UnusedDeclaration> providersOf(_Unit unit) => <UnusedDeclaration>[
    for (final provider in ProviderFile.providersOf(unit.result.unit))
      if (!units.any(
        (other) =>
            other.path != unit.path &&
            (other.isTest || ViewFile.isView(other.path)) &&
            other.names.contains(_keyOf(provider.declaration.declaredFragment?.element)),
      ))
        UnusedDeclaration(
          kind: UnusedCodeKind.provider,
          path: unit.path,
          line: unit.lineOf(provider.declaration.namePart.typeName.offset),
          name: provider.name,
          detail: 'create it in ${_viewOf(provider: provider.name, path: unit.path)}, or remove it',
        ),
  ];

  /// The public members of the providers of [unit], of their states and
  /// of their named extensions, that no view of its folder reads.
  List<UnusedDeclaration> providerMembersOf(_Unit unit) {
    final node = unit.result.unit;
    final providers = ProviderFile.providersOf(node);
    if (providers.isEmpty) return const <UnusedDeclaration>[];
    final folder = p.posix.dirname(unit.path);
    final readers = <_Unit>[
      for (final other in units)
        if (other.isTest || (ViewFile.isView(other.path) && p.posix.dirname(other.path) == folder)) other,
    ];
    final unused = <UnusedDeclaration>[];
    for (final provider in providers) {
      final views = ViewReads(<String>{provider.name, provider.stateName});
      for (final reader in readers) {
        parseString(content: reader.result.content, throwIfDiagnostics: false).unit.accept(views);
        views.clearLocals();
      }
      final state = provider.stateIn(node);
      final owners = <String, List<ClassMember>>{
        provider.name: provider.declaration.body.members,
        if (state != null) provider.stateName: state.body.members,
        for (final declaration in node.declarations.whereType<ExtensionDeclaration>())
          if (declaration.name != null && _extends(extension: declaration, provider: provider))
            declaration.name?.lexeme ?? '': declaration.body.members,
      };
      for (final MapEntry(key: owner, value: members) in owners.entries) {
        for (final member in members) {
          for (final declared in DeclaredMember.of(member)) {
            final name = declared.name.lexeme;
            if (name.startsWith('_') || views.names.contains(name)) continue;
            unused.add(
              UnusedDeclaration(
                kind: UnusedCodeKind.providerMember,
                path: unit.path,
                line: unit.lineOf(declared.name.offset),
                name: '$owner.$name',
              ),
            );
          }
        }
      }
    }
    return unused;
  }

  /// The public widgets of [unit], a file of `widgets/`, no other file
  /// builds.
  List<UnusedDeclaration> widgetsOf(_Unit unit) {
    if (!ViewFile.isWidget(unit.path) || exported.contains(unit.library)) return const <UnusedDeclaration>[];
    final library = unit.result.libraryElement;
    final widgets = <ClassDeclaration>[
      for (final declaration in unit.result.unit.declarations.whereType<ClassDeclaration>())
        if (_isPublicWidget(declaration) && !_isUsedOutside(unit: unit, element: declaration.declaredFragment?.element))
          declaration,
    ];
    if (widgets.isEmpty) return const <UnusedDeclaration>[];
    final public = _publicDeclarationsOf(library);
    final isWholeFile =
        library.fragments.length == 1 &&
        public.length == widgets.length &&
        widgets.every((widget) => public.contains(widget.declaredFragment?.element));
    final changes = isWholeFile
        ? <CodeChange>[CodeChange.deletion(unit.result.path), ..._importsOf(unit)]
        : const <CodeChange>[];
    return <UnusedDeclaration>[
      for (final widget in widgets)
        UnusedDeclaration(
          kind: UnusedCodeKind.widget,
          path: unit.path,
          line: unit.lineOf(widget.namePart.typeName.offset),
          name: widget.namePart.typeName.lexeme,
          detail: isWholeFile ? '' : 'its file declares more, remove it by hand',
          changes: changes,
        ),
    ];
  }

  /// The public top-level constants of [unit], a view, a widget or a
  /// provider, or a part of one, that no other file reads.
  List<UnusedDeclaration> constantsOf(_Unit unit) {
    final library = unit.library;
    if (!ViewFile.isView(library) && !ViewFile.isWidget(library) && !library.endsWith(ProviderFile.suffix) ||
        exported.contains(library)) {
      return const <UnusedDeclaration>[];
    }
    final own = <_Unit>[
      for (final other in units)
        if (other.library == library) other,
    ];
    final unused = <UnusedDeclaration>[];
    for (final variable in TopConstants.publicOf(unit.result.unit)) {
      final element = TopConstants.elementOf(variable);
      if (_isUsedOutside(unit: unit, element: element)) continue;
      final key = _keyOf(element);
      final name = variable.name.lexeme;
      final line = unit.lineOf(variable.name.offset);
      if (own.any((other) => other.names.contains(key))) {
        if (ViewFile.isWidget(library)) continue;
        final private = '_$name';
        final isTaken = own.any((other) => _writes(unit: other.result.unit, name: private));
        unused.add(
          UnusedDeclaration(
            kind: UnusedCodeKind.localConstant,
            path: unit.path,
            line: line,
            name: name,
            detail: isTaken ? "'$private' is taken, rename it by hand" : '',
            changes: isTaken
                ? const <CodeChange>[]
                : _renames(variable: variable, unit: unit, own: own, name: private, key: key),
          ),
        );
        continue;
      }
      unused.add(
        UnusedDeclaration(
          kind: UnusedCodeKind.constant,
          path: unit.path,
          line: line,
          name: name,
          changes: <CodeChange>[_removal(variable: variable, unit: unit)],
        ),
      );
    }
    return unused;
  }

  /// Whether a file of another library than [unit] names [element].
  bool _isUsedOutside({required _Unit unit, required Element? element}) {
    final key = _keyOf(element);
    return key == null || units.any((other) => other.library != unit.library && other.names.contains(key));
  }

  /// The removal of the import of [unit] from every other file read.
  List<CodeChange> _importsOf(_Unit unit) => <CodeChange>[
    for (final other in units)
      if (other.library != unit.library)
        for (final directive in other.result.unit.directives.whereType<ImportDirective>())
          if (directive.libraryImport?.importedLibrary?.firstFragment.source.fullName == unit.result.path)
            _deletion(
              unit: other,
              range: removedLines(content: other.result.content, start: directive.offset, end: directive.end),
            ),
  ];

  /// The removal of [variable], with its comments and the blank line it
  /// leaves, or only its name, its value and a comma when it shares its
  /// declaration, as in `const int a = 1, b = 2;`.
  static CodeChange _removal({required VariableDeclaration variable, required _Unit unit}) {
    final list = variable.parent;
    final declaration = list?.parent;
    if (list is! VariableDeclarationList || declaration == null) {
      return _deletion(unit: unit, range: SourceRange(variable.offset, variable.length));
    }
    final variables = list.variables;
    final index = variables.indexOf(variable);
    final SourceRange range;
    if (variables.length > 1) {
      range = index < variables.length - 1
          ? SourceRange(variable.offset, variables[index + 1].offset - variable.offset)
          : SourceRange(variables[index - 1].end, variable.end - variables[index - 1].end);
    } else {
      range = removedLines(content: unit.result.content, start: declaration.offset, end: declaration.end);
    }
    return _deletion(unit: unit, range: range);
  }

  /// The renaming of [variable] to [name], with every use of it in [own],
  /// the files of its library.
  static List<CodeChange> _renames({
    required VariableDeclaration variable,
    required _Unit unit,
    required List<_Unit> own,
    required String name,
    required String? key,
  }) {
    final length = variable.name.length;
    return <CodeChange>[
      CodeChange(path: unit.result.path, offset: variable.name.offset, length: length, replacement: name),
      for (final other in own)
        for (final offset in (_Offsets(key)..read(other.result.unit)).offsets)
          CodeChange(path: other.result.path, offset: offset, length: length, replacement: name),
    ];
  }

  static CodeChange _deletion({required _Unit unit, required SourceRange range}) =>
      CodeChange(path: unit.result.path, offset: range.offset, length: range.length, replacement: '');

  /// The libraries of `lib/` that another library of `lib/` exports, from
  /// the root of the app.
  static List<String> _exportedBy({required List<_Unit> units, required String root}) {
    final exported = <String>[];
    for (final unit in units) {
      if (unit.isTest) continue;
      for (final directive in unit.result.unit.directives.whereType<ExportDirective>()) {
        final target = directive.libraryExport?.exportedLibrary?.firstFragment.source.fullName;
        if (target == null) continue;
        final library = _Unit.inPackage(path: target, root: root);
        if (library != unit.library && !exported.contains(library)) exported.add(library);
      }
    }
    return exported;
  }

  /// Whether [declaration] is a public widget, its `State` left out.
  static bool _isPublicWidget(ClassDeclaration declaration) {
    final element = declaration.declaredFragment?.element;
    return element != null &&
        !element.isPrivate &&
        element.allSupertypes.any((type) => FlutterElement.isFlutterClass(element: type.element, name: 'Widget'));
  }

  /// The public declarations of [library].
  static List<Element> _publicDeclarationsOf(LibraryElement library) => <Element>[
    for (final element in <Element>[
      ...library.classes,
      ...library.enums,
      ...library.mixins,
      ...library.extensions,
      ...library.extensionTypes,
      ...library.typeAliases,
      ...library.topLevelFunctions,
      ...library.topLevelVariables,
    ])
      if (element.name != null && !element.isPrivate) element,
  ];

  /// Whether [extension] extends the state or the class of [provider].
  static bool _extends({required ExtensionDeclaration extension, required ProviderDeclaration provider}) {
    final extended = extension.declaredFragment?.element.extendedType.element;
    return extended != null &&
        (extended == provider.state.element || extended == provider.declaration.declaredFragment?.element);
  }

  /// The file of the view of [provider], declared in the file at [path]:
  /// `http_settings_view.dart` for `http_settings_provider.dart`.
  static String _viewOf({required String provider, required String path}) {
    final base = FeatureFolder.baseOf(p.posix.basename(path));
    if (base != null) return '$base${ViewFile.suffix}';
    return ViewFile.fileNameOf(provider.replaceFirst(RegExp(r'Provider$'), ''));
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

  /// Whether [unit] writes the identifier [name] anywhere.
  static bool _writes({required CompilationUnit unit, required String name}) {
    for (Token token = unit.beginToken; !token.isEof; token = token.next ?? unit.endToken) {
      if (token.isIdentifier && token.lexeme == name) return true;
    }
    return false;
  }
}

/// The key a use of [element] is counted on, the same in every file: its
/// library, its class for a member, and its name. A getter or a setter
/// counts on its variable, and a constructor on its class.
String? _keyOf(Element? element) {
  if (element == null) return null;
  var target = element.baseElement;
  if (target is PropertyAccessorElement) target = target.variable.baseElement;
  if (target is ConstructorElement) target = target.enclosingElement;
  final owner = target.enclosingElement;
  final member = owner == null || owner is LibraryElement ? '' : '${owner.name}.';
  return '${target.library?.uri}#$member${target.name}';
}

/// The keys of the declarations a file names, its declarations, its
/// comments and the names of its `show` and `hide` left out.
final class _Names extends RecursiveAstVisitor<void> {
  final Set<String> keys = <String>{};

  void read(CompilationUnit unit) => unit.accept(this);

  @override
  void visitComment(Comment node) {}

  @override
  void visitHideCombinator(HideCombinator node) {}

  @override
  void visitNamedType(NamedType node) {
    _add(node.element);
    super.visitNamedType(node);
  }

  @override
  void visitShowCombinator(ShowCombinator node) {}

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!node.inDeclarationContext()) _add(node.element);
    super.visitSimpleIdentifier(node);
  }

  void _add(Element? element) {
    final key = _keyOf(element);
    if (key != null) keys.add(key);
  }
}

/// The offsets of the names of a file that read the declaration of a key.
final class _Offsets extends RecursiveAstVisitor<void> {
  final String? key;
  final List<int> offsets = <int>[];

  _Offsets(this.key);

  void read(CompilationUnit unit) => unit.accept(this);

  @override
  void visitComment(Comment node) {}

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (!node.inDeclarationContext() && _keyOf(node.element) == key) offsets.add(node.offset);
    super.visitSimpleIdentifier(node);
  }
}
