# fiber_app_lints

The analyzer plugin of [fiber_app](../README.md). An app never adds it: `include: package:fiber_app/lints.yaml` turns it on, and its rules are documented in [lints](../doc/lints.md).

It is a package of its own, nested in `fiber_app` like the [DevTools app](../devtools/README.md), because the analysis server compiles a plugin with `dart compile`, which refuses Flutter and any package with build hooks. `fiber_app` needs both, so the plugin lives here, in pure Dart, and `fiber_app` depends on it:

| Library | What it holds |
| --- | --- |
| `main.dart` | The plugin the analysis server loads. |
| `app_lints.dart` | The rules, for `dart run fiber_app:fix`. |
| `assets.dart` | The reading of the assets of an app: the tree of `assets/`, the `flutter:` section of the pubspec, the getters the code uses. |
| `strings.dart` | The texts of an app: the CSV file, its table, the generated getters, their usages and the texts written twice. |

The commands of `fiber_app`, such as `dart run fiber_app:assets_unused` and `dart run fiber_app:strings`, read assets and strings through `assets.dart` and `strings.dart`, so they and the rules always agree. This package never depends on `fiber_app`, and the CI fails as soon as it reaches Flutter or a package with build hooks, even through another package.

## Test

```sh
dart pub get
dart test
```

The [example](example) loads the plugin for real. `flutter pub get`, then `dart analyze` there reports one diagnostic per rule about provider.
