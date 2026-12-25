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
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';

/// The text of a raw log written as a typed message: its template, its
/// parameters and the arguments of its call.
///
/// ```dart
/// // Logan.info(message: 'Paying $amountCents cents for ${_cart.lines.length} lines.')
/// draft.template; // 'Paying {amountCents} cents for {lines} lines.'
/// draft.parameters; // '{required int amountCents, required int lines}'
/// draft.arguments; // 'amountCents: amountCents, lines: _cart.lines.length'
/// ```
///
/// A value the text shows becomes a parameter named after its variable, or
/// after its last getter past `length` and `value`, or after what a method
/// is called on; a value of a type a log message cannot take, such as a
/// `Uri`, is given as its `toString()`.
final class LogMessageDraft {
  /// The types a parameter of a log message takes, nullable or in a `List`.
  static const List<String> loggable = <String>['String', 'int', 'double', 'num', 'bool', 'DateTime', 'Duration'];

  /// The getters a parameter is not named after, such as `length` in
  /// `_cart.lines.length`.
  static const List<String> _plainGetters = <String>['length', 'value'];

  /// The text of the message, a `{name}` for each value it shows.
  final String template;

  /// The words of the text, out of its values, the method is named after.
  final List<String> words;

  /// The parameters of the message, as declared.
  final String parameters;

  /// The arguments of the call of the message.
  final String arguments;

  const LogMessageDraft._({
    required this.template,
    required this.words,
    required this.parameters,
    required this.arguments,
  });

  /// The draft of the raw log [invocation], or null when its text or its
  /// arguments cannot be written as a typed message.
  static LogMessageDraft? of(MethodInvocation invocation) {
    Expression? text;
    final passed = <String>[];
    for (final argument in invocation.argumentList.arguments) {
      if (argument is! NamedArgument) return null;
      switch (argument.name.lexeme) {
        case 'message':
          text = argument.argumentExpression;
        case 'tag':
          continue;
        case 'error' || 'stackTrace':
          passed.add(argument.name.lexeme);
        default:
          return null;
      }
    }
    final template = StringBuffer();
    final names = <String>[];
    final types = <String>[];
    final values = <String>[];
    final sources = <String>[];
    final literals = StringBuffer();
    if (text is SimpleStringLiteral) {
      if (text.value.contains(RegExp('[{}]'))) return null;
      template.write(text.value);
      literals.write(text.value);
    } else if (text is StringInterpolation) {
      for (final element in text.elements) {
        if (element is InterpolationString) {
          if (element.value.contains(RegExp('[{}]'))) return null;
          template.write(element.value);
          literals.write(' ${element.value} ');
          continue;
        }
        if (element is! InterpolationExpression) return null;
        final expression = element.expression;
        final source = expression.toSource();
        var index = sources.indexOf(source);
        if (index < 0) {
          final staticType = expression.staticType;
          if (staticType == null || staticType is DynamicType || staticType is InvalidType) return null;
          final loggable = _typeOf(staticType);
          final isNullable = staticType.nullabilitySuffix == NullabilitySuffix.question;
          final type = loggable ?? (isNullable ? 'String?' : 'String');
          var name = _nameOf(expression);
          while (names.contains(name) || passed.contains(name)) {
            name = '${name}Value';
          }
          names.add(name);
          sources.add(source);
          types.add(type);
          values.add(
            loggable != null
                ? source
                : '${expression is SimpleIdentifier || expression is PrefixedIdentifier || expression is PropertyAccess ? source : '($source)'}${isNullable ? '?' : ''}.toString()',
          );
          index = values.length - 1;
        }
        template.write('{${names[index]}}');
      }
    } else {
      return null;
    }
    final optional = <String>[
      if (passed.contains('error')) 'Object? error',
      if (passed.contains('stackTrace')) 'StackTrace? stackTrace',
    ];
    final declared = <String>[
      for (var index = 0; index < names.length; index++) 'required ${types[index]} ${names[index]}',
      ...optional,
    ];
    final arguments = <String>[
      for (var index = 0; index < names.length; index++) '${names[index]}: ${values[index]}',
      for (final argument in invocation.argumentList.arguments)
        if (argument is NamedArgument && passed.contains(argument.name.lexeme))
          '${argument.name.lexeme}: ${argument.argumentExpression.toSource()}',
    ];
    return LogMessageDraft._(
      template: template.toString(),
      words: RegExp('[A-Za-z]+').allMatches(literals.toString()).map((match) => match.group(0)!).toList(),
      parameters: declared.isEmpty ? '' : '{${declared.join(', ')}}',
      arguments: arguments.join(', '),
    );
  }

  static String _nameOf(Expression expression) {
    final name = switch (expression) {
      SimpleIdentifier(:final name) => name,
      PrefixedIdentifier(:final prefix, :final identifier) =>
        _plainGetters.contains(identifier.name) ? prefix.name : identifier.name,
      PropertyAccess(:final target?, :final propertyName) =>
        _plainGetters.contains(propertyName.name) ? _nameOf(target) : propertyName.name,
      MethodInvocation(:final target?) => _nameOf(target),
      MethodInvocation(:final methodName) => methodName.name,
      _ => 'value',
    };
    final bare = name.replaceFirst(RegExp('^_+'), '');
    return bare.isEmpty ? 'value' : bare;
  }

  static String? _typeOf(DartType? type) {
    if (type == null) return null;
    final element = type.element;
    final isLoggable =
        loggable.contains(element?.name) ||
        element is EnumElement ||
        (type is InterfaceType &&
            type.isDartCoreList &&
            type.typeArguments.length == 1 &&
            _typeOf(type.typeArguments.single) != null);
    return isLoggable ? type.getDisplayString() : null;
  }
}
