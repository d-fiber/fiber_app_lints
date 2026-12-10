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

import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

/// The quick fix of `theme_class_shape`: adds the `final` a class of the
/// theme misses, or the `const` its constructor misses.
///
/// ```dart
/// class Radii extends FiberRadii {  // final class Radii extends FiberRadii {
///   Radii();                        //   const Radii();
/// final class Radii() extends ...   // final class const Radii() extends ...
/// ```
///
/// The `const` is added only where it compiles: to the one unnamed
/// constructor of the class, without parameters or body, when the class
/// has no instance field and gives `super(...)` constant arguments only.
/// A class with another modifier, such as `base`, and any other mistake
/// of the shape are left to the author.
final class AddThemeKeyword extends ResolvedCorrectionProducer {
  /// The fix kind.
  static const kind = FixKind('fiber.fix.addThemeKeyword', DartFixKindPriority.standard, "Add '{0}'");
  String _keyword = '';

  /// The fix for the diagnostic of [context].
  AddThemeKeyword({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  List<String> get fixArguments => <String>[_keyword];

  @override
  FixKind get fixKind => kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final declaration = node.thisOrAncestorOfType<ClassDeclaration>();
    if (declaration == null) return;
    final constructor = node.thisOrAncestorOfType<ConstructorDeclaration>();
    final primary = node.thisOrAncestorOfType<PrimaryConstructorDeclaration>();
    final int offset;
    if (constructor != null) {
      if (!_canBeConst(constructor: constructor, declaration: declaration)) return;
      _keyword = 'const';
      offset = (constructor.externalKeyword?.next ?? constructor.firstTokenAfterCommentAndMetadata).offset;
    } else if (primary != null && (diagnosticLength ?? selectionLength) == primary.length) {
      final isPlain =
          primary.constKeyword == null &&
          primary.constructorName == null &&
          primary.formalParameters.parameters.isEmpty &&
          !_hasField(declaration);
      if (!isPlain) return;
      _keyword = 'const';
      offset = primary.typeName.offset;
    } else if (declaration.namePart.typeName.offset == (diagnosticOffset ?? selectionOffset) &&
        declaration.finalKeyword == null &&
        declaration.abstractKeyword == null &&
        declaration.baseKeyword == null &&
        declaration.interfaceKeyword == null &&
        declaration.sealedKeyword == null &&
        declaration.mixinKeyword == null) {
      _keyword = 'final';
      offset = declaration.classKeyword.offset;
    } else {
      return;
    }
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleInsertion(offset, '$_keyword ');
    });
  }

  /// Whether `const` before [constructor] compiles: the only constructor of
  /// [declaration], unnamed, without parameters or body, in a class without
  /// an instance field, and whose initializers are constant.
  static bool _canBeConst({required ConstructorDeclaration constructor, required ClassDeclaration declaration}) {
    final constructors = declaration.body.members.whereType<ConstructorDeclaration>();
    return constructors.length == 1 &&
        constructor.constKeyword == null &&
        constructor.factoryKeyword == null &&
        constructor.name == null &&
        constructor.parameters.parameters.isEmpty &&
        constructor.body is EmptyFunctionBody &&
        !_hasField(declaration) &&
        constructor.initializers.every(
          (initializer) =>
              initializer is SuperConstructorInvocation &&
              initializer.argumentList.arguments.every((argument) => _isConstant(argument.argumentExpression)),
        );
  }

  static bool _hasField(ClassDeclaration declaration) =>
      declaration.body.members.any((member) => member is FieldDeclaration && !member.isStatic);

  /// Whether [expression] is a constant: a literal, a `const` creation, or
  /// a read of a constant variable.
  static bool _isConstant(Expression expression) => switch (expression) {
    Literal() => true,
    InstanceCreationExpression(:final isConst) => isConst,
    Identifier(:final element) => switch (element) {
      GetterElement(:final variable) => variable.isConst,
      VariableElement(:final isConst) => isConst,
      _ => false,
    },
    _ => false,
  };
}
