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

import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:fiber_app_lints/src/analysis/code/generated_file.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';
import 'package:fiber_app_lints/src/analysis/theme/theme_part.dart';
import 'package:fiber_app_lints/src/analysis/view/view_file.dart';

/// A warning on values of one kind written out several times in a file,
/// such as two `AnalytikaId('...')`: they are a family, held by one enum
/// of the provider.
///
/// Each value of the enum carries what goes with it, the id of the
/// analytics, a tag of the logs, a key, so everything about the family is
/// changed in one place, and a value cannot be misspelt on its way.
///
/// Bad, then good:
///
/// ```dart
/// // add_task_view.dart
/// Tracked(id: const AnalytikaId('save_task'), child: ...),
/// Tracked(id: const AnalytikaId('save_draft'), child: ...),
///
/// // add_task_provider.dart
/// enum AddTaskAction {
///   save(AnalytikaId('save_task')),
///   saveDraft(AnalytikaId('save_draft'));
///
///   final AnalytikaId analytikaId;
///
///   const AddTaskAction(this.analytikaId);
/// }
///
/// // add_task_view.dart
/// Tracked(id: AddTaskAction.save.analytikaId, child: ...),
/// Tracked(id: AddTaskAction.saveDraft.analytikaId, child: ...),
/// ```
///
/// A screen counts as one place: its view and every widget of its
/// `widgets/` folder are read together, so a family split between the view
/// and a tile is found too. Any other file counts alone.
///
/// Only the classes of Fiber, of the services and of the app count: the
/// values of Flutter, such as `EdgeInsets.all(8)`, are not a family. The
/// theme, in `lib/src/common/theme/`, is the list of the values of the app,
/// such as the `Font` of each system in a `ThemeFont`, and is not read, nor
/// are the generated files.
final class LiteralFamilyInEnum extends AnalysisRule {
  /// The diagnostic: `{0}` is the class, `{1}` how many times it is
  /// written, `{2}` where: this file, or this screen.
  static const LintCode code = LintCode(
    'literal_family_in_enum',
    'This {0} is written by hand, one of {1} in {2}.',
    correctionMessage:
        'Make them the values of an enum in the provider, each carrying its '
        '{0}, and read Enum.value.<field> instead.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  LiteralFamilyInEnum()
    : super(
        name: 'literal_family_in_enum',
        description:
            'Values of one kind written several times in a file are the '
            'values of an enum.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }
}

/// Reports the values that break [LiteralFamilyInEnum].
final class _Visitor extends SimpleAstVisitor<void> {
  final LiteralFamilyInEnum rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    final path = file == null ? null : FeatureFolder.pathInPackage(file);
    if (file == null || path == null || isGeneratedPath(path) || path.startsWith('${ThemePart.folder}/')) return;
    final found = _Creations();
    node.accept(found);
    final screen = _screenFilesOf(file);
    final elsewhere = <String, int>{};
    for (final other in screen) {
      if (other.path == file.path) continue;
      final named = _Named();
      _parse(other)?.accept(named);
      named.counts.forEach((name, count) {
        elsewhere[name] = (elsewhere[name] ?? 0) + count;
      });
    }
    final where = screen.isEmpty ? 'this file' : 'this screen';
    for (final MapEntry(key: element, value: creations) in found.byClass.entries) {
      final total = creations.length + _countOf(element: element, elsewhere: elsewhere);
      if (total < 2) continue;
      for (final creation in creations) {
        rule.reportAtNode(creation, arguments: <Object>[creation.constructorName.type.name.lexeme, total, where]);
      }
    }
  }

  /// How many values of [element] the other files of the screen write,
  /// from [elsewhere]: `Id('a')` and `Id.named('a')` count, `Id.parse('a')`
  /// does not, since `parse` is not a constructor of `Id`.
  static int _countOf({required InterfaceElement element, required Map<String, int> elsewhere}) {
    final name = element.name;
    if (name == null) return 0;
    var count = elsewhere[name] ?? 0;
    for (final constructor in element.constructors) {
      final constructorName = constructor.name;
      if (constructorName != null) {
        count += elsewhere['$name.$constructorName'] ?? 0;
      }
    }
    return count;
  }

  /// The files of the screen of [file] when it is a view or one of its
  /// widgets: the views of the feature folder and every file of its
  /// `widgets/`, or none for any other file.
  static List<File> _screenFilesOf(File file) {
    final Folder feature;
    if (ViewFile.isView(file.path)) {
      feature = file.parent;
    } else if (_widgetsFolderOf(file) case final widgets?) {
      feature = widgets.parent;
    } else {
      return const <File>[];
    }
    return <File>[
      for (final child in FeatureFolder.childrenOf(feature))
        if (child is File && ViewFile.isView(child.path))
          child
        else if (child is Folder && child.shortName == FeatureFolder.widgets)
          ..._dartFilesIn(folder: child, seen: <String>{}),
    ];
  }

  /// The nearest `widgets/` folder above [file] inside `lib/`, or `null`
  /// when [file] is in none: a `widgets` folder above `lib/` is not the
  /// one of a screen.
  static Folder? _widgetsFolderOf(File file) {
    for (var folder = file.parent; !folder.isRoot && folder.shortName != 'lib'; folder = folder.parent) {
      if (folder.shortName == FeatureFolder.widgets) return folder;
    }
    return null;
  }

  /// The Dart files of [folder] and its subfolders written by hand, the
  /// generated `*.g.dart` files left out. A folder reached again through a
  /// link, kept in [seen], is read once.
  static List<File> _dartFilesIn({required Folder folder, required Set<String> seen}) {
    if (!seen.add(FeatureFolder.realPathOf(folder))) return const <File>[];
    return <File>[
      for (final child in FeatureFolder.childrenOf(folder))
        if (child is File && child.path.endsWith('.dart') && !child.path.endsWith('.g.dart'))
          child
        else if (child is Folder)
          ..._dartFilesIn(folder: child, seen: seen),
    ];
  }

  /// The unit of [file], parsed without being resolved, or `null` when it
  /// cannot be read.
  static CompilationUnit? _parse(File file) {
    try {
      return parseString(content: file.readAsStringSync(), throwIfDiagnostics: false).unit;
    } on FileSystemException {
      return null;
    }
  }
}

/// How many values each class gets from literals alone, outside an enum,
/// in a unit that is not resolved: `AnalytikaId('save')` is read by the
/// name of its class.
final class _Named extends RecursiveAstVisitor<void> {
  final Map<String, int> counts = <String, int>{};

  @override
  void visitEnumDeclaration(EnumDeclaration node) {}

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final type = node.constructorName.type.name.lexeme;
    final constructor = node.constructorName.name?.name;
    _count(name: constructor == null ? type : '$type.$constructor', arguments: node.argumentList);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = _createdClassOf(node);
    if (name != null) {
      _count(name: name, arguments: node.argumentList);
    }
    super.visitMethodInvocation(node);
  }

  /// What [node] seems to create, read without the types: `Id` for
  /// `Id('save')` and `prefix.Id('save')`, `Id.named` for
  /// `Id.named('save')` and `prefix.Id.named('save')`, which counts only
  /// when `named` is a constructor of `Id`, or `null` for a call of a
  /// function or a method.
  static String? _createdClassOf(MethodInvocation node) {
    final method = node.methodName.name;
    return switch (node.target) {
      null => method,
      SimpleIdentifier(:final name) when _isClassName(name) => '$name.$method',
      SimpleIdentifier() when _isClassName(method) => method,
      PrefixedIdentifier(:final identifier) when _isClassName(identifier.name) => '${identifier.name}.$method',
      _ => null,
    };
  }

  static bool _isClassName(String name) => name.isNotEmpty && name[0] == name[0].toUpperCase() && name[0] != '_';

  void _count({required String name, required ArgumentList arguments}) {
    if (!_isWrittenByHand(arguments)) return;
    counts[name] = (counts[name] ?? 0) + 1;
  }
}

/// The creations of a class of Fiber, the services or the app, from
/// literals alone, outside an enum, by their class.
final class _Creations extends RecursiveAstVisitor<void> {
  final Map<InterfaceElement, List<InstanceCreationExpression>> byClass =
      <InterfaceElement, List<InstanceCreationExpression>>{};

  @override
  void visitEnumDeclaration(EnumDeclaration node) {}

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final element = node.constructorName.type.element;
    if (element is InterfaceElement && _isOwn(element) && _isWrittenByHand(node.argumentList)) {
      byClass.putIfAbsent(element, () => <InstanceCreationExpression>[]).add(node);
    }
    super.visitInstanceCreationExpression(node);
  }

  /// Whether [element] is a class of Fiber, the services or the app, and
  /// not of Dart or Flutter.
  static bool _isOwn(InterfaceElement element) =>
      !element.library.uri.isScheme('dart') && !FlutterElement.isFlutter(element);
}

/// Whether every value of [arguments], at least one, is written by hand:
/// a literal such as `'save'`, `-1` or `true`, or a collection of them.
bool _isWrittenByHand(ArgumentList arguments) =>
    arguments.arguments.isNotEmpty && arguments.arguments.every((argument) => _isLiteral(argument.argumentExpression));

bool _isLiteral(Expression expression) => switch (expression) {
  PrefixExpression(:final operator, :final operand) =>
    operator.lexeme == '-' && (operand is IntegerLiteral || operand is DoubleLiteral),
  ParenthesizedExpression(:final expression) => _isLiteral(expression),
  StringInterpolation() => false,
  ListLiteral(:final elements) || SetOrMapLiteral(:final elements) => elements.every(
    (element) => switch (element) {
      Expression() => _isLiteral(element),
      MapLiteralEntry(:final key, :final value) => _isLiteral(key) && _isLiteral(value),
      _ => false,
    },
  ),
  RecordLiteral() => false,
  Literal() => true,
  _ => false,
};
