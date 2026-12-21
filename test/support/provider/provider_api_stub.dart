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

/// The public API of provider, in `package:fiber_app`, declarations only, as the
/// rule tests compile against it.
///
/// It must mirror the real package: `provider_api_stub_test.dart`
/// fails when a class, constructor, parameter, field or method differs.
const providerApiStub = r'''
import 'dart:async';

import 'flutter.dart';

// package:fiber_log/write.dart, the type of the log getter: it has no member,
// only the getters the builder writes for the groups of log messages

sealed class LogGroups {}

// lib/src/scope/ (create.dart, provider.dart, provider_read.dart)

typedef Create<T> = T Function(BuildContext context);

extension ProviderReadExtension on BuildContext {
  T read<T extends ChangeNotifier>() => throw UnimplementedError();
}

typedef ProviderWidgetBuilder<T> = Widget Function(BuildContext context, T provider, Widget? child);

sealed class Provider<T extends ChangeNotifier> extends StatelessWidget {
  final ProviderWidgetBuilder<T> builder;
  final Widget? child;

  const factory Provider({
    Key? key,
    required Create<T> create,
    required ProviderWidgetBuilder<T> builder,
    Widget? child,
  }) = _CreatingProvider<T>;

  const factory Provider.value({
    Key? key,
    required T value,
    required ProviderWidgetBuilder<T> builder,
    Widget? child,
  }) = _ValueProvider<T>;

  const Provider._({super.key, required this.builder, required this.child});
}

final class _CreatingProvider<T extends ChangeNotifier> extends Provider<T> {
  final Create<T> create;

  const _CreatingProvider({super.key, required this.create, required super.builder, super.child}) : super._();

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}

final class _ValueProvider<T extends ChangeNotifier> extends Provider<T> {
  final T value;

  const _ValueProvider({super.key, required this.value, required super.builder, super.child}) : super._();

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}

// lib/src/select/provider_selector.dart, lib/src/consumer/provider_builder.dart

typedef ProviderSelector<T> = Object? Function(T provider);

typedef ProviderBuilderCallback<T> = Widget Function(T provider);

typedef ProviderChildBuilderCallback<T> = Widget Function(T provider, Widget child);

final class ProviderBuilder<T extends ChangeNotifier> extends StatefulWidget {
  final ProviderBuilderCallback<T>? builder;
  final ProviderChildBuilderCallback<T>? childBuilder;
  final Widget? child;
  final ProviderSelector<T>? select;
  final String? debugLabel;
  final bool isUpdatingWhenHidden;

  const ProviderBuilder({
    super.key,
    required ProviderBuilderCallback<T> this.builder,
    this.select,
    this.debugLabel,
    this.isUpdatingWhenHidden = false,
  })  : childBuilder = null,
        child = null;

  const ProviderBuilder.child({
    super.key,
    required ProviderChildBuilderCallback<T> builder,
    required Widget this.child,
    this.select,
    this.debugLabel,
    this.isUpdatingWhenHidden = false,
  })  : childBuilder = builder,
        builder = null;

  @override
  State<ProviderBuilder<T>> createState() => throw UnimplementedError();
}

// lib/src/scope/ (provider_state_notifier.dart, multi/provider_multi.dart,
// multi/provider_multi_2.dart to multi/provider_multi_6.dart)

final class ProviderStateNotifier<P extends ChangeNotifier>
    extends StatelessWidget {
  final TransitionBuilder? _builder;
  final Widget? _child;

  ProviderStateNotifier({
    super.key,
    required Create<P> create,
    bool? isLazy,
    this._builder,
    this._child,
  });

  ProviderStateNotifier.value({
    super.key,
    required P value,
    this._builder,
    this._child,
  });

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}

abstract base class ProviderMulti extends StatelessWidget {
  const ProviderMulti({super.key});

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}

final class ProviderMulti2<P1 extends ChangeNotifier, P2 extends ChangeNotifier>
    extends ProviderMulti {
  final P1 Function()? create1;
  final P2 Function()? create2;
  final Widget Function(BuildContext context, P1 provider1, P2 provider2)
      builder;

  const ProviderMulti2({
    super.key,
    required P1 Function() this.create1,
    required P2 Function() this.create2,
    required this.builder,
  });

  const ProviderMulti2.withContext({
    super.key,
    required P1 Function(BuildContext context) create1,
    required P2 Function(BuildContext context) create2,
    required this.builder,
  }) : create1 = null, create2 = null;

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}

final class ProviderMulti3<P1 extends ChangeNotifier, P2 extends ChangeNotifier,
    P3 extends ChangeNotifier> extends ProviderMulti {
  final P1 Function()? create1;
  final P2 Function()? create2;
  final P3 Function()? create3;
  final Widget Function(BuildContext context, P1 provider1, P2 provider2, P3 provider3) builder;

  const ProviderMulti3({
    super.key,
    required P1 Function() this.create1,
    required P2 Function() this.create2,
    required P3 Function() this.create3,
    required this.builder,
  });

  const ProviderMulti3.withContext({
    super.key,
    required P1 Function(BuildContext context) create1,
    required P2 Function(BuildContext context) create2,
    required P3 Function(BuildContext context) create3,
    required this.builder,
  }) : create1 = null, create2 = null, create3 = null;

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}

final class ProviderMulti4<
    P1 extends ChangeNotifier,
    P2 extends ChangeNotifier,
    P3 extends ChangeNotifier,
    P4 extends ChangeNotifier> extends ProviderMulti {
  final P1 Function()? create1;
  final P2 Function()? create2;
  final P3 Function()? create3;
  final P4 Function()? create4;
  final Widget Function(BuildContext context, P1 provider1, P2 provider2, P3 provider3, P4 provider4) builder;

  const ProviderMulti4({
    super.key,
    required P1 Function() this.create1,
    required P2 Function() this.create2,
    required P3 Function() this.create3,
    required P4 Function() this.create4,
    required this.builder,
  });

  const ProviderMulti4.withContext({
    super.key,
    required P1 Function(BuildContext context) create1,
    required P2 Function(BuildContext context) create2,
    required P3 Function(BuildContext context) create3,
    required P4 Function(BuildContext context) create4,
    required this.builder,
  }) : create1 = null, create2 = null, create3 = null, create4 = null;

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}

final class ProviderMulti5<
    P1 extends ChangeNotifier,
    P2 extends ChangeNotifier,
    P3 extends ChangeNotifier,
    P4 extends ChangeNotifier,
    P5 extends ChangeNotifier> extends ProviderMulti {
  final P1 Function()? create1;
  final P2 Function()? create2;
  final P3 Function()? create3;
  final P4 Function()? create4;
  final P5 Function()? create5;
  final Widget Function(BuildContext context, P1 provider1, P2 provider2, P3 provider3, P4 provider4, P5 provider5) builder;

  const ProviderMulti5({
    super.key,
    required P1 Function() this.create1,
    required P2 Function() this.create2,
    required P3 Function() this.create3,
    required P4 Function() this.create4,
    required P5 Function() this.create5,
    required this.builder,
  });

  const ProviderMulti5.withContext({
    super.key,
    required P1 Function(BuildContext context) create1,
    required P2 Function(BuildContext context) create2,
    required P3 Function(BuildContext context) create3,
    required P4 Function(BuildContext context) create4,
    required P5 Function(BuildContext context) create5,
    required this.builder,
  }) : create1 = null, create2 = null, create3 = null, create4 = null, create5 = null;

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}

final class ProviderMulti6<
    P1 extends ChangeNotifier,
    P2 extends ChangeNotifier,
    P3 extends ChangeNotifier,
    P4 extends ChangeNotifier,
    P5 extends ChangeNotifier,
    P6 extends ChangeNotifier> extends ProviderMulti {
  final P1 Function()? create1;
  final P2 Function()? create2;
  final P3 Function()? create3;
  final P4 Function()? create4;
  final P5 Function()? create5;
  final P6 Function()? create6;
  final Widget Function(BuildContext context, P1 provider1, P2 provider2, P3 provider3, P4 provider4, P5 provider5, P6 provider6) builder;

  const ProviderMulti6({
    super.key,
    required P1 Function() this.create1,
    required P2 Function() this.create2,
    required P3 Function() this.create3,
    required P4 Function() this.create4,
    required P5 Function() this.create5,
    required P6 Function() this.create6,
    required this.builder,
  });

  const ProviderMulti6.withContext({
    super.key,
    required P1 Function(BuildContext context) create1,
    required P2 Function(BuildContext context) create2,
    required P3 Function(BuildContext context) create3,
    required P4 Function(BuildContext context) create4,
    required P5 Function(BuildContext context) create5,
    required P6 Function(BuildContext context) create6,
    required this.builder,
  }) : create1 = null, create2 = null, create3 = null, create4 = null, create5 = null, create6 = null;

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}

// lib/src/scope/provider_setup_error.dart

sealed class ProviderSetupError extends StateError {
  ProviderSetupError(super.message);
}

final class ProviderMissingContentError extends ProviderSetupError {
  final Type notifierType;

  ProviderMissingContentError(this.notifierType) : super('');
}

final class ProviderSelfReadError extends ProviderSetupError {
  final Type notifierType;

  ProviderSelfReadError(this.notifierType) : super('');
}

// lib/src/navigation/provider_route_observer.dart

final class ProviderRouteObserver extends NavigatorObserver {}

// lib/src/notifier/ and lib/src/select/versioned.dart

abstract class ProviderNotifier<T> with ChangeNotifier {
  static bool isDebugWarningNotifyAfterDispose = true;

  final T state;

  final List<StreamSubscription<Object?>> _subscriptions = [];

  bool _disposed = false;

  ProviderNotifier(this.state);

  bool get isDisposed => _disposed;

  LogGroups get log => throw UnimplementedError();

  @override
  void notifyListeners() {}

  void initState(BuildContext context) {}

  void lifeCycle({required BuildContext context, required AppLifecycleState lifecycle}) {}

  void ready(BuildContext context) {}

  void visible(BuildContext context) {}

  void hidden() {}

  VoidCallback listenTo<S extends ChangeNotifier, V>({
    required S source,
    required void Function(V value) onChange,
    required V Function(S source) select,
    bool isFiredImmediately = false,
  }) => () {};

  @override
  void dispose() {
    _disposed = true;
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
  }
}

mixin ProviderTickerMixin<T> on ProviderNotifier<T> implements TickerProvider {
  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);
}

extension AutoDisposeExtension on StreamSubscription<Object?> {
  void store<T>(ProviderNotifier<T> provider) {
    if (provider._disposed) {
      unawaited(cancel());
      return;
    }
    provider._subscriptions.add(this);
  }
}

abstract interface class Versioned {
  int get version;
}

// lib/src/consumer/render/ (provider_opacity.dart, provider_paint.dart)

typedef ProviderPainterCallback<T> = void Function(T provider, Canvas canvas, Size size);

final class ProviderOpacity<T extends ChangeNotifier> extends StatefulWidget {
  final double Function(T provider) opacity;
  final Widget? child;
  final bool isSemanticsAlwaysIncluded;
  final bool isUpdatingWhenHidden;

  const ProviderOpacity({
    super.key,
    required this.opacity,
    this.child,
    this.isSemanticsAlwaysIncluded = false,
    this.isUpdatingWhenHidden = false,
  });

  @override
  State<ProviderOpacity<T>> createState() => throw UnimplementedError();
}

final class ProviderPaint<T extends ChangeNotifier> extends StatefulWidget {
  final ProviderPainterCallback<T> painter;
  final ProviderSelector<T>? select;
  final Size size;
  final Widget? child;
  final bool isComplex;
  final bool isChanging;
  final bool isUpdatingWhenHidden;

  const ProviderPaint({
    super.key,
    required this.painter,
    this.select,
    this.size = Size.zero,
    this.child,
    this.isComplex = false,
    this.isChanging = false,
    this.isUpdatingWhenHidden = false,
  });

  @override
  State<ProviderPaint<T>> createState() => throw UnimplementedError();
}
''';
