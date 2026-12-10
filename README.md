# fiber_app_lints

The analyzer plugin of [fiber_app](../README.md): the rules of the app side of a Fiber project and those of provider, with their quick fixes.

You never declare this package. `fiber_app` depends on it, and `include: package:fiber_app/lints.yaml` turns it on, so `dart analyze` and your editor point at a broken rule while you type. The rules of a Fiber app only run in a package that lists `fiber_app` under `dependencies`; they never look at the tests or the generated files. The rules about provider run wherever the plugin does.

## Usage

In the `analysis_options.yaml` of your app:

```yaml
include: package:fiber_app/lints.yaml
```

Then restart the analysis server once after the first `flutter pub get`, so it loads the plugin.

## Documentation

The [fiber_app_lints documentation](https://docs.page/d-fiber/fiber_flutter/tooling/app-lints) covers the opt-in rules, why a rule is never silenced and applying the fixes, and the [lints guide](https://docs.page/d-fiber/fiber_flutter/app/lints) lists every rule, with what it reports and what to write instead.

For maintainers, [fiber_app_lints internals](https://docs.page/d-fiber/fiber_flutter/contributing/tooling/app-lints) describes how the plugin is built. The changes are in [CHANGELOG.md](CHANGELOG.md).
