## 1.0.0

* Adds the analyzer plugin `fiber_app_lints`, which `package:fiber_app/lints.yaml` turns on, so an app never declares it.
* Adds the rules about provider, checked in any code that uses provider: `stale_provider_read`, `select_builder_mismatch`, `select_mutable_object`, `prefer_provider_select`, `untyped_provider_builder` and `unstored_subscription`, and the opt-in `unguarded_notify` and `unremoved_listener`.
* Adds the rules of the app side of a Fiber project, checked only in a package that depends on `fiber_app`: the imports (`fiber_imports_only`, `services_only_import`), the texts and assets (`no_hardcoded_text`, `no_hardcoded_asset`, `unused_asset`, `unused_string`, `repeated_string`), the routes (`use_typed_navigation`), the formatting (`use_format`), the layout of the app (`app_layout`), and the shape of the providers and the views.
* Checks the rules shared with the services side, from `fiber_lint_foundation`, in a package that depends on `fiber_app`.
* Adds quick fixes, such as adding or completing a `select`, adding `.store(this)`, guarding a notify with an equality check, moving a repeated text to `common` and removing an unused one, which the editor offers and `dart run fiber_app:fix` applies, and the `AddSelect` assist.
* Leaves the tests and the generated files out of the rules of the app side.
* Adds `package:fiber_app_lints/assets.dart` and `package:fiber_app_lints/strings.dart`, the reading of the assets and the strings that the commands of `fiber_app` share with the rules.
* Requires Dart 3.13 or later.
