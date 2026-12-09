# fiber_app_lints internals

For the people who change this package: why it is a package of its own, what its libraries hold, and how its code and tests are laid out. The [README](../README.md) and the docs site are for the people who use it.

## Why a package of its own

The analysis server compiles a plugin with `dart compile`, which refuses Flutter and any package with build hooks. `fiber_app` needs both: Flutter, and `sqlite3` through the logs and the analytics. So the plugin lives here, in pure Dart, nested in `fiber_app` like the [DevTools app](../../devtools/README.md), and `fiber_app` depends on it, never the other way round.

`dart run bin/check_analyzer_plugins.dart`, from `tool/ci` at the root of the repository, fails as soon as the plugin reaches Flutter or a package with build hooks, even through another package.

## The libraries

| Library | What it holds |
| --- | --- |
| `main.dart` | The plugin the analysis server loads, `AppPlugin`, which registers the rules and the `AddSelect` assist. |
| `app_lints.dart` | `providerLints` and `appLints`, which `dart run fiber_app:fix` applies next to the `commonLints` of `fiber_lint_foundation`. |
| `assets.dart` | The reading of the assets of an app: the tree of `assets/`, the `flutter:` section of the pubspec, the getters the code uses. |
| `strings.dart` | The texts of an app: the CSV file, its table, the generated getters, their usages and the texts written twice. |

The commands of `fiber_app`, such as `dart run fiber_app:assets_unused` and `dart run fiber_app:strings`, read the assets and the strings through `assets.dart` and `strings.dart`, so the commands and the rules `unused_asset`, `unused_string` and `repeated_string` always agree.

## How the code is organized

```
lib/src/
  app_lints.dart  the lists of rules, with their fixes
  rules/          one folder per category: imports/, provider/, select/, view/, strings/, assets/...
  fixes/          the quick fixes, in the same categories
  analysis/       what the rules share: the AST helpers, the reads of a builder, the
                  types of provider, the project (AppOnlyRule, FiberAppProject)...
  assets/         the reading of the assets, exported by assets.dart
  strings/        the reading of the strings, exported by strings.dart
```

`AppOnlyRule` wraps every rule of `appLints` and `commonLints` once, where the plugin registers them, so that they only run in a package that lists `fiber_app` under `dependencies`. It keeps the name, the codes and the messages of the wrapped rule, so `// ignore:` comments and `diagnostics:` settings stay the same. The rules of `providerLints` are not wrapped: they hold in any code that uses provider.

## The tests

```shell
dart pub get
dart test
```

`test/src` mirrors `lib/src`. The tests of the rules about provider analyze code against `test/support/provider/provider_api_stub.dart`, a copy of the public API of provider, because the plugin cannot depend on Flutter; `provider_api_stub_test.dart` fails as soon as the copy and the real API differ. `test/integration` checks whole screens with every rule about provider at once. The [example](../example/lib/stale_provider_read.dart) loads the plugin for real, by path, with the opt-in rules turned on.

To add a rule, follow [Add a rule](https://docs.page/d-fiber/fiber_flutter/app/lints#add-a-rule) in the lints guide.
