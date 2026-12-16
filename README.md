<h1 align="center">fiber_app_lints</h1>

<p align="center">
  <strong>The analyzer plugin of fiber_app: the rules of the app side of a Fiber project and those of provider, with their quick fixes.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_app_lints"><img src="https://img.shields.io/pub/v/fiber_app_lints.svg" alt="pub version"></a>
  <a href="https://github.com/d-fiber/fiber_app_lints/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber_app_lints/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://pub.dev/packages/fiber_app_lints/score"><img src="https://img.shields.io/pub/points/fiber_app_lints" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber_app_lints/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_app_lints/latest/">API reference</a> |
  <a href="https://github.com/d-fiber/fiber_app_lints/blob/main/example/README.md">Example</a> |
  <a href="https://github.com/d-fiber/fiber_app_lints/blob/main/CHANGELOG.md">Changelog</a>
</p>

`dart analyze` and your editor point at a broken rule while you type. The rules of a Fiber app only run in a package that lists [fiber_app](https://github.com/d-fiber/fiber_app) under `dependencies`, and never look at the tests or the generated files. The rules about provider run wherever the plugin does. The package is pure Dart, as the analysis server needs to compile a plugin.

## Features

- **Provider used safely.** State read where it never updates, a builder that reads a value its `select` does not return, a subscription never stored, and opt-in checks for a setter that notifies without a change and a listener never removed.
- **One import for the app.** An app imports `fiber_app` and its services package, nothing else, and keeps to the theme of its family of devices.
- **The theme, everywhere.** No color, style, duration, radius or space written by hand in a view: everything comes from the theme of the app.
- **Quick fixes.** Many rules come with a fix your editor applies, and `dart run fiber_app:fix` applies them to a whole package.

## Installation

You never declare this package: `fiber_app` depends on it. The `analysis_options.yaml` of your app turns it on:

```yaml
include: package:fiber_app/lints.yaml
```

Then restart the analysis server once after the first `flutter pub get`, so it loads the plugin.

## Quick start

An opt-in rule is turned on under `diagnostics:`:

```yaml
plugins:
  fiber_app_lints:
    diagnostics:
      unguarded_notify: true
```

The commands of `fiber_app` read the assets, the strings, the theme and the code through `package:fiber_app_lints/assets.dart`, `strings.dart`, `theme.dart` and `code.dart`, so they always agree with the rules.

## Documentation

- [Example](https://github.com/d-fiber/fiber_app_lints/blob/main/example/README.md) for a provider reported by a rule and its quick fix.
- [API reference](https://pub.dev/documentation/fiber_app_lints/latest/) for the libraries the commands of `fiber_app` read.
- [Changelog](https://github.com/d-fiber/fiber_app_lints/blob/main/CHANGELOG.md) for every rule and the changes of each version.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber_app_lints/blob/main/LICENSE).
