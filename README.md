# fiber_app_lints

The analyzer plugin of [fiber_app](../README.md): the rules of the app side of a Fiber project and those of provider, with their quick fixes.

You never declare this package. `fiber_app` depends on it, and `include: package:fiber_app/lints.yaml` turns it on, so `dart analyze` and your editor point at a broken rule while you type. The rules of a Fiber app only run in a package that lists `fiber_app` under `dependencies`; they never look at the tests or the generated files. The rules about provider run wherever the plugin does.

It runs inside the analysis server, on your machine or in CI, and never in your app.

## Usage

In the `analysis_options.yaml` of your app:

```yaml
include: package:fiber_app/lints.yaml
```

Then restart the analysis server once after the first `flutter pub get`, so it loads the plugin. From then on, a screen that reads its provider where it is built only once is reported:

```dart
import 'package:fiber_app/fiber_app.dart';

import 'counter_provider.dart';

final class CounterView extends StatelessWidget {
  const CounterView({super.key});

  @override
  Widget build(BuildContext context) {
    return Provider(
      create: (_) => CounterProvider(),
      builder: (_, provider, _) {
        return Text('${provider.state.count}');
      },
    );
  }
}
```

```text
warning - counter_view.dart:13:24 - 'provider.state.count' is read in Provider.builder, which is built only once: the UI will not update when it changes. Read it inside a ProviderBuilder builder, or ignore this line if a one-time read is intended. - stale_provider_read
```

The [lints guide](../doc/lints.md) lists every rule, with what it reports and what to write instead.

## Turning on the opt-in rules

Two rules about provider, `unguarded_notify` and `unremoved_listener`, are off by default. The analyzer does not merge a `plugins:` block with the one of an included file, so your app writes the whole block again, with the source of the plugin, and turns them on under `diagnostics:`:

```yaml
include: package:fiber_app/lints.yaml

plugins:
  fiber_app_lints:
    git:
      url: https://github.com/d-fiber/fiber_flutter.git
      path: fiber/app/lints
      ref: v1.0.0
    diagnostics:
      unguarded_notify: true
      unremoved_listener: true
```

Give it the same `ref` as `fiber_app`. This is the only case where your app names the plugin.

## Silencing one line

Prefix the name of the rule with the name of the plugin:

```dart
// ignore: fiber_app_lints/stale_provider_read
Text('Opened with ${provider.state.messages.length} messages'),
```

## Applying the fixes

Many rules come with a quick fix that your editor offers on the diagnostic. To apply them to the whole app at once, or to the files and folders you give:

```shell
dart run fiber_app:fix
dart run fiber_app:fix lib/src/features/tasks
```

## Seeing it work

[example/lib](example/lib/stale_provider_read.dart) holds one file per rule about provider. Run `flutter pub get`, then `dart analyze` in `example/`: it reports one diagnostic per rule, the opt-in ones included.

To change this package, see [doc/internals.md](doc/internals.md).
