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
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:fiber_app_lints/src/analysis/code/generated_file.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_values.dart';
import 'package:fiber_app_lints/src/fixes/removed_lines.dart';
import 'package:path/path.dart' as p;

/// A value the app adds to its theme that no file reads, and the code that
/// goes with it when it is removed.
final class UnusedThemeValue {
  /// The file of the theme that declares it, absolute.
  final String path;

  /// The value as a screen reads it: `Theme.spacing.huge`, or
  /// `Theme.colors.feedback` for a group none of whose colors is read.
  final String read;

  /// What to delete to remove it: its getter, with its comments, and the
  /// class of a group.
  final List<SourceRange> removed;

  /// The value [read], declared in [path].
  const UnusedThemeValue({required this.path, required this.read, required this.removed});
}

/// The values the app adds to its theme, in `lib/src/common/theme/`, that
/// no file of `lib/` reads, found on the resolved code of the whole app.
///
/// `fiber theme unused` lists them and `fiber theme clean` removes them.
/// They are not a lint rule: a rule runs again only on the file that
/// changed, so a value read for the first time in a screen would stay
/// reported on its theme file.
///
/// A value is read when the code reaches its getter, through `Theme`, a
/// variable, or another value of the theme, such as
/// `primary.withValues(alpha: const Opacities().highlight)`. A part or a
/// group read whole, as in
/// `final spacing = Theme.spacing;`, reads all its values. A space is also
/// read by its generated `Gap.huge()` or `Separator.huge()`, and a style by
/// its `Text.title1(...)`, `RichText.title1(...)` or `LinkText.title1(...)`.
/// The generated widgets read every space and every style to build these
/// constructors, so those reads do not count; their other reads do, such
/// as the `Theme.colors.action.link` of `LinkText`, the
/// `Theme.colors.outline.separator` and the first width of the borders of
/// `Separator`, or the group of icon sizes of `Icon`, since removing these
/// values would break the widgets. The values that override a getter of
/// Fiber are always read, by Fiber itself: those it requires, written with
/// `@override`, and those it gives a default for, such as the `pressed`
/// color of the interaction, written without. A name in a comment or a string is not a read, and the
/// tests count only with `isIncludingTests`.
///
/// ```dart
/// final unused = await UnusedThemeValues.find(package: '/path/to/app');
/// unused.first.read; // Theme.spacing.huge
/// ```
final class UnusedThemeValues {
  /// The folders of the package whose files read the theme.
  final List<String> folders;

  const UnusedThemeValues._(this.folders);

  /// The unused values of the theme of the app at [package], read by the
  /// files of `lib/`, and of `test/` too with [isIncludingTests]. A value read
  /// only by another unused value is found once that one is removed.
  static Future<List<UnusedThemeValue>> find({required String package, bool isIncludingTests = false}) {
    final root = p.normalize(p.absolute(package));
    return UnusedThemeValues._(<String>[p.join(root, 'lib'), if (isIncludingTests) p.join(root, 'test')])._find(root);
  }

  /// Removes [values] from their files, the edits of each file applied
  /// from its end.
  static void remove(List<UnusedThemeValue> values) {
    final paths = <String>[];
    for (final value in values) {
      if (!paths.contains(value.path)) paths.add(value.path);
    }
    for (final path in paths) {
      final file = File(path);
      var content = file.readAsStringSync();
      final ranges = <SourceRange>[
        for (final value in values)
          if (value.path == path) ...value.removed,
      ]..sort((first, second) => second.offset.compareTo(first.offset));
      var end = content.length;
      for (final range in ranges) {
        if (range.end > end) continue;
        content = content.replaceRange(range.offset, range.end, '');
        end = range.offset;
      }
      file.writeAsStringSync(content);
    }
  }

  Future<List<UnusedThemeValue>> _find(String root) async {
    final collection = AnalysisContextCollection(includedPaths: <String>[root]);
    final context = collection.contextFor(root);
    final units = <ResolvedUnitResult>[];
    for (final folder in folders) {
      if (!Directory(folder).existsSync()) continue;
      for (final entity in Directory(folder).listSync(recursive: true, followLinks: false)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final result = await context.currentSession.getResolvedUnit(p.normalize(entity.path));
        if (result is ResolvedUnitResult) units.add(result);
      }
    }
    final reads = _Reads();
    final parts = <ThemePart, CompilationUnit>{};
    for (final unit in units) {
      final inPackage = p.posix.joinAll(p.split(p.relative(unit.path, from: root)));
      final part = ThemePart.atPath(inPackage);
      if (part != null && part != ThemePart.theme) parts[part] = unit.unit;
      unit.unit.accept(
        _ReadFinder(
          reads: reads,
          isGenerated: isGeneratedPath(inPackage),
          isTheme: inPackage.startsWith('${ThemePart.folder}/'),
        ),
      );
    }
    final unused = <UnusedThemeValue>[];
    for (final MapEntry(key: part, value: unit) in parts.entries) {
      final path = unit.declaredFragment?.source.fullName;
      final content = path == null ? null : File(path).readAsStringSync();
      if (path == null || content == null) continue;
      unused.addAll(_unusedOf(part: part, unit: unit, path: path, content: content, reads: reads));
    }
    await collection.dispose();
    return unused;
  }

  List<UnusedThemeValue> _unusedOf({
    required ThemePart part,
    required CompilationUnit unit,
    required String path,
    required String content,
    required _Reads reads,
  }) {
    final main = part.classIn(unit);
    final element = main?.declaredFragment?.element;
    if (main == null || element == null || reads.isWhole(element)) return const <UnusedThemeValue>[];
    final groups = <InterfaceElement, ClassDeclaration>{
      for (final declaration in unit.declarations.whereType<ClassDeclaration>())
        if (ThemePart.extendedBy(declaration) == null)
          if (declaration.declaredFragment?.element case final InterfaceElement group) group: declaration,
    };
    final unused = <UnusedThemeValue>[];
    SourceRange linesOf(AstNode node) => removedLines(content: content, start: node.offset, end: node.end);
    for (final getter in ThemeValues.gettersOf(main)) {
      final name = getter.name.lexeme;
      final returned = getter.declaredFragment?.element.returnType;
      final group = part.isGrouped && returned is InterfaceType ? groups[returned.element] : null;
      final read = 'Theme.${part.name}.$name';
      if (group != null) {
        final groupElement = group.declaredFragment?.element;
        if (groupElement == null || reads.isWhole(groupElement) || reads.has(getter: getter, owner: part)) continue;
        final values = ThemeValues.gettersOf(group);
        final unread = <MethodDeclaration>[
          for (final value in values)
            if (!ThemeValues.isOverride(value) && !reads.has(getter: value, owner: null)) value,
        ];
        final isRequired = ThemeValues.isOverride(getter) || values.any(ThemeValues.isOverride);
        if (unread.length == values.length && !isRequired) {
          unused.add(UnusedThemeValue(path: path, read: read, removed: <SourceRange>[linesOf(getter), linesOf(group)]));
        } else {
          for (final value in unread) {
            unused.add(
              UnusedThemeValue(path: path, read: '$read.${value.name.lexeme}', removed: <SourceRange>[linesOf(value)]),
            );
          }
        }
        continue;
      }
      if (ThemeValues.isOverride(getter) || reads.has(getter: getter, owner: part)) continue;
      unused.add(UnusedThemeValue(path: path, read: read, removed: <SourceRange>[linesOf(getter)]));
    }
    return unused;
  }
}

/// The values of the theme the code reads, as keys of their getters, and
/// the classes of the theme it reads whole.
final class _Reads {
  final List<String> _getters = <String>[];
  final List<String> _wholes = <String>[];
  final List<String> _constructors = <String>[];

  void addGetter(Element element) => _add(list: _getters, key: _keyOf(element));

  void addWhole(InterfaceElement element) => _add(list: _wholes, key: _keyOf(element));

  /// A read of the generated constructor [name] of the part [part].
  void addConstructor({required ThemePart part, required String name}) =>
      _add(list: _constructors, key: '${part.name}.$name');

  bool isWhole(InterfaceElement element) => _wholes.contains(_keyOf(element));

  /// Whether [getter], a value of [owner] when it is one of a part, is
  /// read.
  bool has({required MethodDeclaration getter, required ThemePart? owner}) {
    final element = getter.declaredFragment?.element;
    if (element == null) return true;
    if (_getters.contains(_keyOf(element))) return true;
    return owner != null && _constructors.contains('${owner.name}.${getter.name.lexeme}');
  }

  static void _add({required List<String> list, required String key}) {
    if (!list.contains(key)) list.add(key);
  }

  static String _keyOf(Element element) {
    final owner = element.enclosingElement;
    final name = element is PropertyAccessorElement ? element.variable.name : element.name;
    return '${element.library?.uri}#${owner is InterfaceElement ? owner.name : ''}.$name';
  }
}

/// Finds the reads of the theme in one file.
final class _ReadFinder extends RecursiveAstVisitor<void> {
  final _Reads reads;
  final bool isGenerated;
  final bool isTheme;

  /// The generated widgets that give a constructor to each value of a part.
  static const Map<String, ThemePart> _widgets = <String, ThemePart>{
    'Gap': ThemePart.spacing,
    'Separator': ThemePart.spacing,
    'Text': ThemePart.fonts,
    'RichText': ThemePart.fonts,
    'LinkText': ThemePart.fonts,
  };

  _ReadFinder({required this.reads, required this.isGenerated, required this.isTheme});

  @override
  void visitComment(Comment node) {}

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final element = node.element;
    if (element is GetterElement && _isOfTheTheme(element)) {
      final owner = element.enclosingElement;
      final isPerValue =
          isGenerated &&
          owner is InterfaceElement &&
          (_isPartClass(owner, ThemePart.spacing) || _isPartClass(owner, ThemePart.fonts));
      if (!isPerValue) reads.addGetter(element.baseElement);
    }
    final type = element is GetterElement ? element.returnType : null;
    if (!isGenerated && !isTheme && type is InterfaceType && _isOfTheTheme(type.element) && !_isSelected(node)) {
      reads.addWhole(type.element);
    }
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitConstructorName(ConstructorName node) {
    _addConstructor(node.element);
    super.visitConstructorName(node);
  }

  @override
  void visitDotShorthandConstructorInvocation(DotShorthandConstructorInvocation node) {
    _addConstructor(node.element);
    super.visitDotShorthandConstructorInvocation(node);
  }

  void _addConstructor(ConstructorElement? constructor) {
    final name = constructor?.name;
    final widget = constructor?.enclosingElement;
    final part = widget == null ? null : _widgets[widget.name];
    final uri = widget?.library.uri;
    if (isGenerated || name == null || part == null || uri == null || !_isGeneratedUri(uri)) return;
    reads.addConstructor(part: part, name: name);
  }

  /// Whether [element] is declared in the theme of the app.
  static bool _isOfTheTheme(Element element) {
    final uri = element.library?.uri;
    return uri != null &&
        uri.isScheme('package') &&
        uri.pathSegments.skip(1).join('/').startsWith('${ThemePart.folder.substring('lib/'.length)}/');
  }

  static bool _isGeneratedUri(Uri uri) =>
      uri.isScheme('package') && isGeneratedPath('lib/${uri.pathSegments.skip(1).join('/')}');

  static bool _isPartClass(InterfaceElement element, ThemePart part) =>
      element.allSupertypes.any((supertype) => supertype.element.name == part.base);

  /// Whether a member of the value [node] reads is selected, as the
  /// `huge` of `Theme.spacing.huge`.
  static bool _isSelected(SimpleIdentifier node) {
    var value = switch (node.parent) {
      PrefixedIdentifier(:final identifier) when identifier == node => node.parent,
      PropertyAccess(:final propertyName) when propertyName == node => node.parent,
      _ => node,
    };
    while (value?.parent is ParenthesizedExpression) {
      value = value?.parent;
    }
    return switch (value?.parent) {
      PrefixedIdentifier(:final prefix) => prefix == value,
      PropertyAccess(:final target) => target == value,
      MethodInvocation(:final target) => target == value,
      _ => false,
    };
  }
}
