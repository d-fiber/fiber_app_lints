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

import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:fiber_app_lints/src/analysis/provider/log_groups.dart';
import 'package:fiber_app_lints/src/analysis/provider/provider_file.dart';
import 'package:fiber_app_lints/src/fixes/logs/log_message_draft.dart';
import 'package:fiber_lint/fiber_lint.dart';

/// The quick fix of `typed_log_messages_only` in the file of a provider:
/// declares the text as a typed message of the group of the file, and
/// calls it with the `log` of the provider.
///
/// ```dart
/// Logan.info(message: 'Paying $amountCents cents for ${_cart.lines.length} lines.');
///
/// // becomes
///
/// @Log(tag: 'payment')
/// abstract final class PaymentLogs {
///   @InfoLog('Paying {amountCents} cents for {lines} lines.')
///   void paying({required int amountCents, required int lines});
/// }
///
/// log.payment.paying(amountCents: amountCents, lines: _cart.lines.length);
/// ```
///
/// A value the text shows becomes a parameter named after its variable, or
/// after its last getter past `length` and `value`, or after what a method
/// is called on; a value of a type a log
/// message cannot take, such as a `Uri`, is given as its `toString()`. The method is named
/// after the first word of the text, with the next ones while the name is
/// taken. Without a group, the fix writes one above the state, named after
/// the provider, with its `part`. The build of the app then writes the
/// message. It is offered inside a provider and its extensions only, where
/// `log` writes the groups of the file.
final class DeclareTypedLogMessage extends SingleLocationFix with FileEdits {
  /// The fix kind.
  static const kind = FixKind(
    'fiber.fix.declareTypedLogMessage',
    DartFixKindPriority.standard,
    'Declare it as a typed log message',
  );

  /// The words a method is never named after.
  static const List<String> _articles = <String>['a', 'an', 'the'];

  /// The fix for the diagnostic of [context].
  DeclareTypedLogMessage({required super.context}) : super(fixKind: kind);

  @override
  List<TextEdit> get edits {
    final invocation = node.thisOrAncestorOfType<MethodInvocation>();
    final call = invocation == null ? null : RawLogCall.of(invocation);
    final annotation = call?.annotation;
    if (invocation == null || call == null || annotation == null) return const <TextEdit>[];
    final receiver = _logOf(invocation);
    final message = LogMessageDraft.of(invocation);
    if (receiver == null || message == null) return const <TextEdit>[];
    final unit = unitResult.unit;
    final group = LogGroups.of(unit).firstOrNull;
    final getter = group == null ? null : _getterOf(group);
    final provider = ProviderFile.providersOf(unit).firstOrNull;
    final anchor = LogGroups.anchorOf(unit);
    if (group != null && getter == null) return const <TextEdit>[];
    if (group == null && (provider == null || anchor == null)) return const <TextEdit>[];
    final taken = <String>[
      if (group != null)
        for (final member in group.body is BlockClassBody ? (group.body as BlockClassBody).members : <ClassMember>[])
          if (member is MethodDeclaration) member.name.lexeme,
    ];
    final name = _nameOf(words: message.words, taken: taken);
    final declaration =
        '  @$annotation(${_literalOf(message.template)})\n'
        '  void $name(${message.parameters});';
    final base = provider == null ? '' : provider.name.replaceFirst(RegExp(r'(Provider|ViewModel)$'), '');
    final tag = base.replaceAllMapped(RegExp('(?<=[a-z0-9])([A-Z])'), (match) => '_${match[1]}').toLowerCase();
    final groupGetter = getter ?? _camelOf(tag);
    final replacement = '$receiver.$groupGetter.$name(${message.arguments})';
    return <TextEdit>[
      Replacement(range: SourceRange(invocation.offset, invocation.length), text: replacement),
      if (group != null)
        ..._declarationIn(group: group, declaration: declaration)
      else ...<TextEdit>[
        Insertion(
          offset: anchor!.offset,
          text:
              "@${LogGroups.annotationOf(unit)}(tag: '$tag')\nabstract final class ${base}Logs {\n$declaration\n}\n\n",
        ),
        ..._logPartOf(unit),
      ],
    ];
  }

  /// The insertion of [declaration] at the end of [group].
  static List<TextEdit> _declarationIn({required ClassDeclaration group, required String declaration}) {
    final body = group.body;
    if (body is! BlockClassBody) return const <TextEdit>[];
    return <TextEdit>[Insertion(offset: body.rightBracket.offset, text: '\n$declaration\n')];
  }

  /// The `part` of the logs fiber_log writes for [unit], when it has none.
  List<TextEdit> _logPartOf(CompilationUnit unit) {
    if (_hasLogPart(unit)) return const <TextEdit>[];
    final part = "part '${_partPathOf(unitResult.uri)}';";
    final directives = unit.directives;
    return <TextEdit>[
      if (directives.isEmpty)
        Insertion(offset: unit.declarations.first.offset, text: '$part\n\n')
      else
        Insertion(offset: directives.last.end, text: '\n\n$part'),
    ];
  }

  /// The `log` the message is written with: the one of the provider,
  /// inside the provider or its extension.
  String? _logOf(MethodInvocation invocation) {
    final container = invocation.thisOrAncestorMatching(
      (entry) => entry is ClassDeclaration || entry is ExtensionDeclaration,
    );
    final Element? owner = switch (container) {
      ClassDeclaration(:final declaredFragment) => declaredFragment?.element,
      ExtensionDeclaration(:final onClause) => onClause?.extendedType.type?.element,
      _ => null,
    };
    return owner != null && ProviderFile.isProvider(owner) ? 'log' : null;
  }

  static String? _getterOf(ClassDeclaration group) {
    for (final meta in group.metadata) {
      if (!LogGroups.isGroup(meta)) continue;
      String? tag;
      String? name;
      for (final argument in meta.arguments?.arguments ?? const <Argument>[]) {
        if (argument is! NamedArgument) continue;
        final value = argument.argumentExpression;
        if (value is! SimpleStringLiteral) return null;
        if (argument.name.lexeme == 'tag') tag = value.value;
        if (argument.name.lexeme == 'name') name = value.value;
      }
      return name ?? (tag == null ? null : _camelOf(tag));
    }
    return null;
  }

  static String _camelOf(String tag) {
    final words = tag.split('_').where((word) => word.isNotEmpty).toList();
    if (words.isEmpty) return tag;
    return <String>[
      words.first,
      for (final word in words.skip(1)) '${word[0].toUpperCase()}${word.substring(1)}',
    ].join();
  }

  static String _nameOf({required List<String> words, required List<String> taken}) {
    final usable = <String>[
      for (final word in words)
        if (Keyword.keywords[word.toLowerCase()] == null && !_articles.contains(word.toLowerCase())) word,
    ];
    if (usable.isEmpty) return _numbered(base: 'message', taken: taken);
    var name = usable.first.toLowerCase();
    for (final word in usable.skip(1)) {
      if (!taken.contains(name)) return name;
      name = '$name${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
    }
    return _numbered(base: name, taken: taken);
  }

  static String _numbered({required String base, required List<String> taken}) {
    if (!taken.contains(base)) return base;
    var index = 2;
    while (taken.contains('$base$index')) {
      index++;
    }
    return '$base$index';
  }

  static String _literalOf(String text) =>
      "'${text.replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll(r'$', r'\$').replaceAll('\n', r'\n')}'";

  static bool _hasLogPart(CompilationUnit unit) =>
      unit.directives.whereType<PartDirective>().any((part) => part.uri.stringValue?.contains('gen/log/') ?? false);

  /// The path of the part fiber_log writes for the file of [uri], from it,
  /// in its tree below `src/features/`, or else below `src/`:
  /// `../../../gen/log/settings/settings_provider.g.dart` for
  /// `lib/src/features/settings/settings_provider.dart`.
  static String _partPathOf(Uri uri) {
    final segments = uri.pathSegments;
    final inSrc = segments.skip(2).toList();
    if (inSrc.length > 1 && inSrc.first == 'features') inSrc.removeAt(0);
    final file = inSrc.removeLast().replaceFirst(RegExp(r'\.dart$'), '.g.dart');
    return '${'../' * (segments.length - 2)}gen/log/${<String>[...inSrc, file].join('/')}';
  }
}
