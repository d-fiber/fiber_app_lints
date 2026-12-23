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
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_folder.dart';
import 'package:fiber_app_lints/src/analysis/feature/feature_widgets.dart';

/// A warning on a widget of a feature that another feature holds too, the
/// same or nearly.
///
/// Four `SegmentedControl` wrappers that differ only by the names of their
/// fields, or five banners that differ by a color and an icon, are fixed
/// five times and drift apart. The app keeps one, in
/// `lib/src/common/widgets/`, with what differs as parameters:
///
/// ```dart
/// // lib/src/features/contacts/contact_list/widgets/filter_control.dart
/// // lib/src/features/weather/forecast/widgets/city_picker.dart
/// return SegmentedControl.standard(segments: labels.map((label) => Segment(label: label)).toList(), ...);
///
/// // lib/src/common/widgets/choice_control.dart, used by both features
/// ```
///
/// Two widgets are the same when their code is, the names they declare
/// aside, and their `build` calls two constructors at least. They are
/// nearly the same when their `build` calls six constructors at least, and
/// 80 % of the chains of constructors and named arguments, such as
/// `DecoratedBox/child:Padding/child:Row`, are common: a color, an icon,
/// a text or a closing button differ. Only the `widgets/` folders of the
/// features are compared; two widgets of one feature are not reported.
/// The files are read again only when one of them changes.
final class DuplicateWidgetAcrossFeatures extends AnalysisRule {
  /// Where the app keeps the widgets its features share.
  static const String place = 'lib/src/common/widgets/';

  /// The diagnostic: `{0}` is the widget, `{1}` the other one, `{2}` its
  /// file.
  static const LintCode code = LintCode(
    'duplicate_widget_across_features',
    "The widget '{0}' repeats '{1}' of another feature, in {2}.",
    correctionMessage: 'Move one copy to $place, give it what differs as parameters, and use it from both features.',
    severity: DiagnosticSeverity.WARNING,
  );

  /// The rule, as the plugin registers it.
  DuplicateWidgetAcrossFeatures()
    : super(
        name: 'duplicate_widget_across_features',
        description: 'A widget two features hold is written once, in $place.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (context.isInTestDirectory || !context.isInLibDir) return;
    registry.addCompilationUnit(this, _Visitor(rule: this, context: context));
  }

  /// The widget of another feature among [others] that [shape] repeats:
  /// the first with the same code, or else the most alike, or `null`.
  static WidgetShape? repeatedBy({required WidgetShape shape, required List<WidgetShape> others}) {
    final candidates = <WidgetShape>[
      for (final other in others)
        if (other.feature != shape.feature) other,
    ];
    final same = candidates.where(shape.isSameCode).firstOrNull;
    if (same != null) return same;
    WidgetShape? best;
    var bestSimilarity = WidgetShape.similar;
    for (final other in candidates) {
      final similarity = shape.similarityTo(other);
      if (similarity >= bestSimilarity) {
        best = other;
        bestSimilarity = similarity;
      }
    }
    return best;
  }
}

/// Reports the widgets that break [DuplicateWidgetAcrossFeatures].
final class _Visitor extends SimpleAstVisitor<void> {
  final DuplicateWidgetAcrossFeatures rule;
  final RuleContext context;

  _Visitor({required this.rule, required this.context});

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final file = context.currentUnit?.file;
    final package = file == null ? null : FeatureFolder.packageOf(file);
    final path = file == null ? null : FeatureFolder.pathInPackage(file);
    final feature = path == null ? null : WidgetShape.featureOf(path);
    if (package == null || path == null || feature == null) return;
    final others = <WidgetShape>[
      for (final shape in FeatureWidgets.of(package).shapes)
        if (shape.path != path) shape,
    ];
    final declarations = <String, ClassDeclaration>{
      for (final declaration in node.declarations.whereType<ClassDeclaration>())
        declaration.namePart.typeName.lexeme: declaration,
    };
    for (final shape in WidgetShape.allOf(node, feature: feature, path: path)) {
      final repeated = DuplicateWidgetAcrossFeatures.repeatedBy(shape: shape, others: others);
      final declaration = declarations[shape.name];
      if (repeated == null || declaration == null) continue;
      rule.reportAtToken(declaration.namePart.typeName, arguments: <Object>[shape.name, repeated.name, repeated.path]);
    }
  }
}
