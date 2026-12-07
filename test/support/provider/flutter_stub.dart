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

/// A minimal stand-in for the parts of `package:flutter` that the tests
/// use. The rules match classes by name,
/// and the widgets of `provider` by library URI, so the real Flutter
/// SDK is not needed.
const flutterStub = r'''
import 'dart:async';

typedef VoidCallback = void Function();

abstract class Listenable {
  const Listenable();
  void addListener(void Function() listener);
  void removeListener(void Function() listener);
}
mixin class ChangeNotifier implements Listenable {
  bool get hasListeners => false;
  @override
  void addListener(void Function() listener) {}
  @override
  void removeListener(void Function() listener) {}
  void notifyListeners() {}
  void dispose() {}
}
class ValueNotifier<T> extends ChangeNotifier {
  ValueNotifier(this.value);
  T value;
}

enum TargetPlatform { android, fuchsia, iOS, linux, macOS, windows }
enum Brightness { dark, light }
enum Orientation { portrait, landscape }
enum AppLifecycleState { detached, resumed, inactive, hidden, paused }

class BuildContext {}
abstract class Key {
  const Key();
}
class GlobalKey<T> extends Key {
  GlobalKey();
}
abstract class Widget {
  const Widget({this.key});
  final Key? key;
}
abstract class StatelessWidget extends Widget {
  const StatelessWidget({super.key});
  Widget build(BuildContext context);
}
abstract class State<T extends StatefulWidget> {}
abstract class StatefulWidget extends Widget {
  const StatefulWidget({super.key});
  State<StatefulWidget> createState();
}
typedef TransitionBuilder = Widget Function(BuildContext context, Widget? child);
class Offset {
  const Offset(this.dx, this.dy);
  static const Offset zero = Offset(0, 0);
  final double dx;
  final double dy;
}
class Size {
  const Size(this.width, this.height);
  static const Size zero = Size(0, 0);
  final double width;
  final double height;
}
class EdgeInsets {
  const EdgeInsets.all(this.value);
  static const EdgeInsets zero = EdgeInsets.all(0);
  final double value;
}
class Canvas {}
class Text extends Widget {
  const Text(String data);
}
class Column extends Widget {
  const Column({List<Widget> children = const []});
}
class Builder extends Widget {
  const Builder({required Widget Function(BuildContext) builder});
}
class ListView extends Widget {
  ListView.builder({
    required int itemCount,
    required Widget Function(BuildContext, int) itemBuilder,
  });
}
class ElevatedButton extends Widget {
  const ElevatedButton({
    required void Function()? onPressed,
    required Widget child,
  });
}
class TextField extends Widget {
  const TextField({void Function(String)? onChanged, Object? controller});
}
class TextFormField extends Widget {
  const TextFormField({String? initialValue, void Function(String)? onChanged});
}
class TextEditingController extends ChangeNotifier {
  String text = '';
}
class Form extends Widget {
  const Form({Key? key, required Widget child});
}
class AsyncSnapshot<T> {
  T? get data => null;
}
class StreamBuilder<T> extends Widget {
  const StreamBuilder({
    Stream<T>? stream,
    T? initialData,
    required Widget Function(BuildContext, AsyncSnapshot<T>) builder,
  });
}
class FutureBuilder<T> extends Widget {
  const FutureBuilder({
    Future<T>? future,
    required Widget Function(BuildContext, AsyncSnapshot<T>) builder,
  });
}
class RefreshIndicator extends Widget {
  const RefreshIndicator({
    required Future<void> Function() onRefresh,
    required Widget child,
  });
}
class PopupMenuEntry<T> extends Widget {
  const PopupMenuEntry();
}
class PopupMenuItem<T> extends PopupMenuEntry<T> {
  const PopupMenuItem({required Widget child});
}
class PopupMenuButton<T> extends Widget {
  const PopupMenuButton({
    required List<PopupMenuEntry<T>> Function(BuildContext) itemBuilder,
  });
}
class MaterialPageRoute<T> {
  MaterialPageRoute({required Widget Function(BuildContext) builder});
}
class NavigatorObserver {}
class Navigator {
  static void push(BuildContext context, MaterialPageRoute<Object?> route) {}
}
Future<T?> showDialog<T>({
  required BuildContext context,
  required Widget Function(BuildContext) builder,
}) async => null;
typedef TickerCallback = void Function(Duration elapsed);
class Ticker {
  Ticker(TickerCallback onTick);
}
abstract class TickerProvider {
  Ticker createTicker(TickerCallback onTick);
}
''';
