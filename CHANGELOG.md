## 1.0.0

* Adds the analyzer plugin `fiber_app_lints`, which `package:fiber_app/lints.yaml` turns on, so an app never declares it.
* Adds the rules about provider, checked in any code that uses provider: `stale_provider_read`, `select_builder_mismatch`, `select_mutable_object`, `prefer_provider_select`, `untyped_provider_builder` and `unstored_subscription`, and the opt-in `unguarded_notify` and `unremoved_listener`.
* Adds the rules of the app side of a Fiber project, checked only in a package that depends on `fiber_app`: the imports (`fiber_imports_only`, `services_only_import`, and `theme_of_project_family`, which keeps an app to the theme library of the family its `pubspec.yaml` names), the texts and assets (`no_hardcoded_text`, `no_hardcoded_asset`, `unused_asset`, `unused_string`, `repeated_string`), the routes (`use_typed_navigation`), the formatting (`use_format`, which leaves alone what a log writes, through `log.info` in a service or a message of a `@LogMessages` group), the layout of the app (`app_layout`, which keeps the texts in `lib/src/common/strings/strings.csv` and gives the `git mv` for a CSV still at `lib/src/common/strings.csv`), and the shape of the providers and the views.
* Reports a group of log messages declared outside the file of a provider (`log_messages_in_provider`), and one declared below the state or the provider, or a second group of a provider (`log_messages_at_top`), with a quick fix that moves the group above the state.
* Reports an extension the app shares declared outside `lib/src/common/extensions/` (`extension_in_common_extensions`), the extensions of the state of a provider and those without a public name left where they are.
* Checks the rules shared with the services side, from `fiber_lint_foundation`, in a package that depends on `fiber_app`.
* Adds quick fixes, such as adding or completing a `select`, adding `.store(this)`, guarding a notify with an equality check, moving a repeated text to `common` and removing an unused one, which the editor offers and `dart run fiber_app:fix` applies, and the `AddSelect` assist.
* Leaves the tests and the generated files out of the rules of the app side.
* Adds `package:fiber_app_lints/assets.dart` and `package:fiber_app_lints/strings.dart`, the reading of the assets and the strings that the commands of `fiber_app` share with the rules.
* Requires Dart 3.13 or later.
