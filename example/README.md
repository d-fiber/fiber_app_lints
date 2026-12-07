# app_lints example

One small file per rule of app_lints about provider. Each file shows the mistake once,
marked with an `// expect: <rule>` comment on the line before it, and the
fixed version right after, which stays silent.

| File | Rule |
| --- | --- |
| `lib/stale_provider_read.dart` | `stale_provider_read` |
| `lib/select_builder_mismatch.dart` | `select_builder_mismatch` |
| `lib/select_mutable_object.dart` | `select_mutable_object` |
| `lib/prefer_provider_select.dart` | `prefer_provider_select` |
| `lib/untyped_provider_builder.dart` | `untyped_provider_builder` |
| `lib/unstored_subscription.dart` | `unstored_subscription` |
| `lib/unguarded_notify.dart` | `unguarded_notify` (opt-in) |
| `lib/unremoved_listener.dart` | `unremoved_listener` (opt-in) |

The widget demos share the small view model in `lib/provider_counter.dart`.
They import provider from `package:fiber_app/fiber_app.dart`, but the example
lists `fiber_app` under `dev_dependencies` only: it is not an app, so the
rules of a Fiber app stay quiet here and only the rules about provider speak.

The `analysis_options.yaml` here enables the plugin from the parent folder
and turns on the two opt-in rules:

```yaml
plugins:
  fiber_app_lints:
    path: ..
    diagnostics:
      unguarded_notify: true
      unremoved_listener: true
```

## Run it

```sh
flutter pub get
dart analyze
```

It reports exactly eight diagnostics, one per rule, on the lines marked
`// expect:`. Open the folder in your editor to see them inline and try
the quick fixes from the light bulb.
