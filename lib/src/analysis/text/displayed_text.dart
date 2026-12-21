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
import 'package:fiber_app_lints/src/analysis/flutter/flutter_element.dart';

/// A string written in the code that the user reads on screen: a literal
/// with a letter, given to a text parameter of a widget or of a Flutter
/// class, such as `Text('Tasks')` or `InputDecoration(hintText: 'Search')`,
/// or returned by a callback given to a widget or a Flutter class that
/// asks for a text, such as `validator: (value) => 'Enter a title'`.
///
/// A literal without a letter, such as `' • '` or `'$count'`, is not text
/// to translate.
final class DisplayedText {
  /// The names of the parameters that take a text shown to the user.
  static const Set<String> parameterNames = <String>{
    'counterText',
    'data',
    'errorText',
    'helperText',
    'hint',
    'hintText',
    'label',
    'labelText',
    'message',
    'placeholder',
    'prefixText',
    'semanticLabel',
    'semanticsLabel',
    'subtitle',
    'suffixText',
    'text',
    'title',
    'tooltip',
  };
  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);

  /// The words of a parameter name that make what it gives a name for the
  /// code, in lower case.
  static const Set<String> _codeWords = <String>{'key', 'id', 'tag', 'route', 'restoration'};
  static final RegExp _word = RegExp('[A-Z]?[a-z0-9]+|[A-Z]+(?![a-z])');

  const DisplayedText._();

  /// Whether [literal] is a text shown to the user, written in the code.
  ///
  /// A literal inside another one, such as a part of adjacent strings, is
  /// answered by the outer literal only.
  static bool isDisplayed(StringLiteral literal) {
    if (literal.parent is AdjacentStrings || !_hasLetter(literal)) return false;
    final argument = _argumentOf(literal);
    final parameter = argument.correspondingParameter;
    if (parameter != null && _isTextParameter(parameter)) return true;
    final callback = _callbackReturning(argument);
    if (callback == null) return false;
    final callbackParameter = _argumentOf(callback).correspondingParameter;
    return callbackParameter != null && _isTextCallback(callbackParameter);
  }

  /// The closure that returns [value], by its `=>` or by a `return` of its
  /// own body, not of a closure inside it.
  static FunctionExpression? _callbackReturning(AstNode value) {
    final parent = value.parent;
    final body = switch (parent) {
      ExpressionFunctionBody() => parent,
      ReturnStatement() => parent.thisOrAncestorOfType<FunctionBody>(),
      _ => null,
    };
    final function = body?.parent;
    return function is FunctionExpression ? function : null;
  }

  static bool _hasLetter(StringLiteral literal) => switch (literal) {
    SimpleStringLiteral(:final value) => _letter.hasMatch(value),
    StringInterpolation(:final elements) => elements.any(
      (element) => element is InterpolationString && _letter.hasMatch(element.value),
    ),
    AdjacentStrings(:final strings) => strings.any(_hasLetter),
  };

  /// The argument that holds [value]: the value itself, or the
  /// conditional, the switch, the parentheses, the `??`, the `+`, the
  /// method that gives a `String` from it, such as `'save'.toUpperCase()`,
  /// or the name around it.
  static Argument _argumentOf(Expression value) {
    var expression = value;
    while (true) {
      final parent = expression.parent;
      if (parent is NamedArgument) return parent;
      if (parent is SwitchExpressionCase && parent.expression == expression) {
        expression = parent.parent! as SwitchExpression;
      } else if (parent is MethodInvocation &&
          parent.target == expression &&
          (parent.staticType?.isDartCoreString ?? false)) {
        expression = parent;
      } else if (parent is ParenthesizedExpression ||
          (parent is ConditionalExpression && parent.condition != expression) ||
          (parent is BinaryExpression &&
              (parent.operator.lexeme == '??' ||
                  (parent.operator.lexeme == '+' && (parent.staticType?.isDartCoreString ?? false))))) {
        expression = parent! as Expression;
      } else {
        return expression;
      }
    }
  }

  /// Whether [parameter] takes a text shown to the user: a `String`
  /// parameter of a widget or of Flutter named after a text, such as the
  /// `data` of `Text` or the `tooltip` of a button.
  static bool isTextParameter(FormalParameterElement parameter) => _isTextParameter(parameter);

  /// Whether [parameter] takes a callback whose `String` is shown to the
  /// user, such as the `validator` of a `TextFormField`.
  static bool isTextCallback(FormalParameterElement parameter) => _isTextCallback(parameter);

  /// Whether the camelCase [name] names something for the code, such as
  /// `routeKey` or `heroTagOf`, rather than a text.
  static bool isNameForTheCode(String name) => _isNameForTheCode(name);

  static bool _isTextParameter(FormalParameterElement parameter) {
    if (!parameter.type.isDartCoreString || !parameterNames.contains(parameter.name)) {
      return false;
    }
    return _isOfTheInterface(parameter);
  }

  /// Whether [parameter] takes a function that gives a `String`, such as
  /// the `validator` of a `TextFormField`: what it returns is shown.
  ///
  /// A callback named after a key, an id, a tag or a route, such as `keyOf`,
  /// `heroTagOf` or `routeNameOf`, gives a name for the code, not a text.
  static bool _isTextCallback(FormalParameterElement parameter) {
    final type = parameter.type;
    return type is FunctionType &&
        type.returnType.isDartCoreString &&
        !_isNameForTheCode(parameter.name ?? '') &&
        _isOfTheInterface(parameter);
  }

  /// Whether one of the words of the camelCase [name] is one of
  /// [_codeWords]: `heroTagOf` is `hero`, `tag`, `of`.
  static bool _isNameForTheCode(String name) =>
      _word.allMatches(name).any((match) => _codeWords.contains(match.group(0)!.toLowerCase()));

  /// Whether [parameter] belongs to Flutter or to a widget.
  static bool _isOfTheInterface(FormalParameterElement parameter) {
    final owner = parameter.enclosingElement?.enclosingElement;
    return owner is InterfaceElement &&
        (FlutterElement.isFlutter(owner) ||
            owner.allSupertypes.any((type) => FlutterElement.isFlutterClass(element: type.element, name: 'Widget')));
  }
}
