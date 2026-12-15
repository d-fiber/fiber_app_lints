# fiber_app_lints example

An app turns the plugin on through `fiber_app`, in its `analysis_options.yaml`:

```yaml
include: package:fiber_app/lints.yaml

plugins:
  fiber_app_lints:
    diagnostics:
      unguarded_notify: true
```

Then `dart analyze` reports the rules in the code of the app. A provider that listens to a stream without storing the subscription gets `unstored_subscription`, and its quick fix adds `.store(this)`:

```dart
final class TicksProvider extends ProviderNotifier<TicksState> {
  final Stream<void> _ticks = Stream<void>.periodic(const Duration(seconds: 1));

  TicksProvider() : super(TicksState()) {
    _ticks.listen((_) => _onTick()); // unstored_subscription
    _ticks.listen((_) => _onTick()).store(this);
  }

  void _onTick() {
    state.count++;
    notifyListeners();
  }
}
```

`dart run fiber_app:fix` applies every quick fix of the package at once.
