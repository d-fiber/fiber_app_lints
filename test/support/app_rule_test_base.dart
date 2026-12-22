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

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
// `ExpectedDiagnostic` is not exported by the public library.
// ignore: implementation_imports
import 'package:analyzer_testing/src/analysis_rule/pub_package_resolution.dart' show ExpectedDiagnostic;
import 'package:analyzer_testing/utilities/utilities.dart';

/// The few classes of Flutter the rules of app_lints read, at the paths
/// Flutter declares them.
const String _framework = '''
abstract class Widget {
  const Widget({Key? key});
}

class Key {
  const Key(String value);
}

abstract class StatelessWidget extends Widget {
  const StatelessWidget();
}

abstract class StatefulWidget extends Widget {
  const StatefulWidget();
}

abstract class State<T> {}

class BuildContext {}
''';

const String _navigator = '''
import 'framework.dart';

abstract class Route<T> {}

class Navigator extends Widget {
  const Navigator();

  static Future<T?> push<T>(BuildContext context, Route<T> route) async =>
      null;

  static void pop<T>(BuildContext context, [T? result]) {}

  static NavigatorState of(BuildContext context) => NavigatorState();
}

class NavigatorState {
  Future<T?> push<T>(Route<T> route) async => null;

  void pop<T>([T? result]) {}
}
''';

const String _pageRoute = '''
import 'package:flutter/widgets.dart';

class MaterialPageRoute<T> extends Route<T> {
  MaterialPageRoute({required Widget Function(BuildContext) builder});
}
''';

const String _money = '''
class Money {
  const Money(this.minorUnits);
  final int minorUnits;
  double get amount => minorUnits / 100;
}
''';

const String _provider = '''
import 'package:flutter/widgets.dart';

sealed class LogGroups {}

abstract class ProviderNotifier<S> {
  ProviderNotifier(this.state);

  final S state;

  bool get isDisposed => false;

  LogGroups get log => throw UnimplementedError();

  void notifyListeners() {}

  void addListener(void Function() listener) {}

  void Function() listenTo<S, V>({
    required S source,
    required void Function(V value) onChange,
    required V Function(S source) select,
  }) => () {};

  void dispose() {}

  void initState(BuildContext context) {}

  void ready(BuildContext context) {}
}

class ProviderBuilder<T> {
  const ProviderBuilder({required Object? Function(T provider) select});
}
''';

/// The annotations of the log messages, declared by fiber_log and exported
/// by `fiber_app`.
const String _logMessages = '''
final class Log {
  const Log({required String tag, String? name});
}

final class InfoLog {
  const InfoLog(String template);
}
''';

/// The annotations of the log messages of fiber_log 1, where the group was
/// `@LogMessages`.
const String _legacyLogMessages = '''
final class LogMessages {
  const LogMessages({required String tag, String? name});
}

final class InfoLog {
  const InfoLog(String template);
}
''';

const String _services = '''
abstract final class Services {
  static final TaskServices tasks = TaskServices();
  static final NetworkService network = NetworkService();
}

class TaskServices {
  void add(String title) {}
}

class Observed<T> {
  Observed(this.value);

  final T value;

  Stream<T> get stream => const Stream.empty();
}

class NetworkService {
  final Observed<bool> isReachable = Observed<bool>(true);

  Future<void> refresh() async {}
}
''';

const String _widgets = '''
import 'framework.dart';

class Text extends Widget {
  const Text(String this.data, {this.semanticsLabel});
  final String? data;
  final String? semanticsLabel;
}

enum Axis { horizontal, vertical }

class SizedBox extends Widget {
  const SizedBox({super.key, this.width, this.height, this.child});
  final double? width;
  final double? height;
  final Widget? child;
}

class Tooltip extends Widget {
  const Tooltip({this.message, this.child});
  final String? message;
  final Widget? child;
}

class Image extends Widget {
  const Image.asset(String name);
}

class FutureBuilder<T> extends Widget {
  const FutureBuilder({required Future<T>? future});
}

class StreamBuilder<T> extends Widget {
  const StreamBuilder({required Stream<T>? stream});
}

class Opacity extends Widget {
  const Opacity({required this.opacity, this.child});
  final double opacity;
  final Widget? child;
}

class ChangeNotifier {
  void dispose() {}
}

class TextEditingController extends ChangeNotifier {
  TextEditingController({String? text});
  String text = '';
}

class TextFormField extends Widget {
  const TextFormField({String? initialValue});
}

class FocusNode extends ChangeNotifier {}

class ScrollController extends ChangeNotifier {}

abstract class TickerProvider {}

class AnimationController extends ChangeNotifier {
  AnimationController({required TickerProvider vsync});
}

class StatefulBuilder extends StatefulWidget {
  const StatefulBuilder({
    required Widget Function(
      BuildContext context,
      void Function(void Function() change) setState,
    ) builder,
  });
}
''';

const String _material = '''
import 'package:flutter/widgets.dart';

class InputDecoration {
  const InputDecoration({this.hintText, this.labelText});
  final String? hintText;
  final String? labelText;
}

abstract final class Colors {
  static const Color red = Color(0xFFFF0000);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
}

class DropdownMenuItem<T> {
  const DropdownMenuItem({required this.value});
  final T value;
}
''';

/// The dialogs and the messenger of Flutter, which show something above the
/// screen.
const String _dialog = '''
import 'package:flutter/widgets.dart';

Future<T?> showDialog<T>({
  required BuildContext context,
  required Widget Function(BuildContext context) builder,
}) async => null;

Future<T?> showModalBottomSheet<T>({
  required BuildContext context,
  required Widget Function(BuildContext context) builder,
}) async => null;

class SnackBar extends Widget {
  const SnackBar({required Widget content});
}

class ScaffoldMessenger extends Widget {
  const ScaffoldMessenger();

  static ScaffoldMessengerState of(BuildContext context) =>
      ScaffoldMessengerState();
}

class ScaffoldMessengerState {
  void showSnackBar(SnackBar snackBar) {}

  void showMaterialBanner(Widget banner) {}
}
''';

const String _painting = '''
class Color {
  const Color(this.value);
  const Color.fromARGB(int a, int r, int g, int b) : value = a;
  final int value;
  Color withAlpha(int alpha) => Color(alpha);
  Color withValues({double? alpha}) => Color(value);
  Color withOpacity(double opacity) => Color(value);
}

class Offset {
  const Offset(double dx, double dy);
}

class BoxShadow {
  const BoxShadow({Color color = const Color(0), Offset offset = const Offset(0, 0), double blurRadius = 0});
}

class BorderSide {
  const BorderSide({Color color = const Color(0), double width = 1});
}

class Border {
  const Border.all({Color color = const Color(0), double width = 1});
}

abstract class Curve {
  const Curve();
}

class Cubic extends Curve {
  const Cubic(double a, double b, double c, double d);
}

abstract final class Curves {
  static const Cubic easeIn = Cubic(0.42, 0, 1, 1);
  static const Cubic easeOut = Cubic(0, 0, 0.58, 1);
}

class MaterialColor extends Color {
  const MaterialColor(super.value, Map<int, Color> swatch);
}

class FontWeight {
  const FontWeight._(this.value);
  final int value;
  static const FontWeight w400 = FontWeight._(400);
  static const FontWeight w700 = FontWeight._(700);
}

class IconData {
  const IconData(this.codePoint);
  final int codePoint;
}

class TextStyle {
  const TextStyle({this.color, this.fontSize, this.fontFamily, this.decoration});
  final Color? color;
  final double? fontSize;
  final String? fontFamily;
  final TextDecoration? decoration;
  TextStyle copyWith({
    Color? color,
    double? fontSize,
    String? fontFamily,
    List<String>? fontFamilyFallback,
    String? package,
  }) => TextStyle(
    color: color ?? this.color,
    fontSize: fontSize ?? this.fontSize,
    fontFamily: fontFamily ?? this.fontFamily,
  );
  TextStyle merge(TextStyle? other) => this;
}

class TextDecoration {
  const TextDecoration._();
  static const TextDecoration underline = TextDecoration._();
}

abstract class Decoration {
  const Decoration();
}

class BoxDecoration extends Decoration {
  const BoxDecoration({this.color});
  final Color? color;
}

abstract class EdgeInsetsGeometry {
  const EdgeInsetsGeometry();
}

class EdgeInsets extends EdgeInsetsGeometry {
  const EdgeInsets.all(double value);
  const EdgeInsets.symmetric({double vertical = 0, double horizontal = 0});
  const EdgeInsets.only({double left = 0, double top = 0, double right = 0, double bottom = 0});
  const EdgeInsets.fromLTRB(double left, double top, double right, double bottom);
  static const EdgeInsets zero = EdgeInsets.all(0);
}

class EdgeInsetsDirectional extends EdgeInsetsGeometry {
  const EdgeInsetsDirectional.all(double value);
  const EdgeInsetsDirectional.only({double start = 0, double top = 0, double end = 0, double bottom = 0});
}

abstract class BorderRadiusGeometry {
  const BorderRadiusGeometry();
}

class Radius {
  const Radius.circular(double radius);
}

class BorderRadius extends BorderRadiusGeometry {
  const BorderRadius.circular(double radius);
  const BorderRadius.all(Radius radius);
}

abstract class Gradient {
  const Gradient();
}

abstract class ImageProvider<T extends Object> {
  const ImageProvider();
}

abstract class InlineSpan {
  const InlineSpan();
}
''';

/// A test of one rule of app_lints, with `package:flutter/widgets.dart` and
/// `package:material_ui/material_ui.dart`, which the deprecated
/// `package:flutter/material.dart` exports, reduced to the few classes the
/// rules read, `package:fiber_app/mobile.dart` to the `Money` of money
/// ([_money]), provider ([_provider], with the `LogGroups` of its `log`),
/// the `NavigatorView` annotation of navigator and the annotations of the
/// log messages ([_logMessages]) it exports from fiber_log,
/// `package:fiber_log/write.dart` to `log`, its `info` and those
/// annotations, and the generated `package:services/gen/services.g.dart`
/// to [_services]. The package under test depends on `fiber_app`, as an app
/// does.
abstract base class AppRuleTest extends AnalysisRuleTest {
  /// Whether fiber_log is written as its version 1, where the logger was
  /// `Log` and the annotation of a group `@LogMessages`, rather than
  /// `Logan` and `@Log`.
  bool get isLegacyLog => false;

  /// The entry library of the mobile family of `fiber_app`,
  /// `package:fiber_app/mobile.dart`, reduced to what the rules read.
  String get fiberAppEntry =>
      "export 'package:fiber_log/write.dart' show InfoLog, ${isLegacyLog ? 'Log, LogMessages' : 'Log, Logan'};\n"
      "export 'src/values/money/amounts/money.dart';\n"
      "export 'src/navigation/navigator_view.dart';\n"
      "export 'src/state/provider.dart';\n";

  @override
  void setUp() {
    newPackage('flutter')
      ..addFile('lib/src/widgets/framework.dart', _framework)
      ..addFile('lib/src/painting/painting.dart', _painting)
      ..addFile('lib/src/widgets/text.dart', _widgets)
      ..addFile('lib/src/widgets/navigator.dart', _navigator)
      ..addFile(
        'lib/widgets.dart',
        "export 'src/painting/painting.dart';\n"
            "export 'src/widgets/framework.dart';\n"
            "export 'src/widgets/navigator.dart';\n"
            "export 'src/widgets/text.dart';\n",
      )
      ..addFile('lib/material.dart', "export 'package:material_ui/material_ui.dart';\n");
    newPackage('material_ui')
      ..addFile('lib/src/input_decorator.dart', _material)
      ..addFile('lib/src/page.dart', _pageRoute)
      ..addFile('lib/src/dialog.dart', _dialog)
      ..addFile(
        'lib/material_ui.dart',
        "export 'package:flutter/widgets.dart';\n"
            "export 'src/input_decorator.dart';\n"
            "export 'src/page.dart';\n"
            "export 'src/dialog.dart';\n",
      );
    newPackage('fiber_app')
      ..addFile('lib/src/values/money/amounts/money.dart', _money)
      ..addFile('lib/src/state/provider.dart', _provider)
      ..addFile(
        'lib/src/navigation/navigator_view.dart',
        'final class NavigatorView {\n'
            '  const NavigatorView({required String name, bool isInitial = false});\n'
            '}\n',
      )
      ..addFile('lib/mobile.dart', fiberAppEntry);
    newPackage('fiber_log')
      ..addFile('lib/src/annotation/log_messages.dart', isLegacyLog ? _legacyLogMessages : _logMessages)
      ..addFile(
        'lib/write.dart',
        "export 'src/annotation/log_messages.dart';\n"
            '\n'
            'final class LogWriter {\n'
            '  const LogWriter();\n'
            '\n'
            '  void info({required String message, Map<String, Object?>? data}) {}\n'
            '}\n'
            '\n'
            'const LogWriter log = LogWriter();\n'
            '\n'
            'abstract final class ${isLegacyLog ? 'Log' : 'Logan'} {\n'
            '  static void info({required String message, Map<String, Object?>? data}) {}\n'
            '}\n',
      );
    newPackage('fiber_analytika')
        .addFile('lib/fiber_analytika.dart', 'extension type const AnalytikaId(String name) implements Object {}\n');
    newPackage('services').addFile('lib/gen/services.g.dart', _services);
    super.setUp();
    dependOnFiberApp(true);
  }

  /// Writes the `pubspec.yaml` of the package under test, with `fiber_app`
  /// in its dependencies when [isApp] is true, as an app of a Fiber project.
  void dependOnFiberApp(bool isApp) => newPubspecYamlFile(
    testPackageRootPath,
    pubspecYamlContent(name: 'test', dependencies: <String>[if (isApp) 'fiber_app']),
  );

  /// [body] after the import of `package:material_ui/material_ui.dart`.
  String source(String body) => "import 'package:material_ui/material_ui.dart';\n\n$body";

  /// Asserts the diagnostics of [code], written in `lib/[file]`, on the
  /// first occurrence of each of [at].
  ///
  /// A `^` in a snippet of [at] starts the diagnostic inside it: `'int ^step'`
  /// expects it on the `step` of the first `int step`. A second `^` ends
  /// it: `'=> ^Counter^()'` expects it on the `Counter` of `=> Counter()`.
  Future<void> assertInFile({required String file, required String code, List<String> at = const <String>[]}) {
    final written = newFile('$testPackageLibPath/$file', code);
    return assertDiagnosticsInFile(written.path, <ExpectedDiagnostic>[
      for (final snippet in at) _inside(code: code, snippet: snippet),
    ]);
  }

  ExpectedDiagnostic _inside({required String code, required String snippet}) {
    final start = snippet.indexOf('^');
    final text = snippet.replaceAll('^', '');
    final offset = code.indexOf(text);
    final end = snippet.indexOf('^', start + 1) - 1;
    return start < 0 ? lint(offset, text.length) : lint(offset + start, (end < 0 ? text.length : end) - start);
  }

  /// The diagnostic on the first [literal] of [code].
  ExpectedDiagnostic at({required String code, required String literal}) => lint(code.indexOf(literal), literal.length);
}
