# fiber_app_lints

[![pub package](https://img.shields.io/pub/v/fiber_app_lints.svg)](https://pub.dev/packages/fiber_app_lints)
[![CI](https://github.com/d-fiber/fiber_app_lints/actions/workflows/ci.yml/badge.svg)](https://github.com/d-fiber/fiber_app_lints/actions/workflows/ci.yml)

The analyzer plugin of [fiber_app](https://github.com/d-fiber/fiber_app): the rules of the app side of a Fiber project and those of provider, with their quick fixes.

You never declare this package. `fiber_app` depends on it, and `include: package:fiber_app/lints.yaml` turns it on, so `dart analyze` and your editor point at a broken rule while you type. The rules of a Fiber app only run in a package that lists `fiber_app` under `dependencies`; they never look at the tests or the generated files. The rules about provider run wherever the plugin does. The package is pure Dart, as the analysis server needs to compile a plugin.

## Usage

In the `analysis_options.yaml` of your app:

```yaml
include: package:fiber_app/lints.yaml
```

Then restart the analysis server once after the first `flutter pub get`, so it loads the plugin. An opt-in rule is turned on under `diagnostics:`:

```yaml
plugins:
  fiber_app_lints:
    diagnostics:
      unguarded_notify: true
```

`dart run fiber_app:fix` applies the quick fixes to a whole package. The commands of `fiber_app` read the assets, the strings, the theme and the code through `package:fiber_app_lints/assets.dart`, `strings.dart`, `theme.dart` and `code.dart`, so they always agree with the rules.

The changes are in [CHANGELOG.md](https://github.com/d-fiber/fiber_app_lints/blob/main/CHANGELOG.md).
