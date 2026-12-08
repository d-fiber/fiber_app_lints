## Unreleased

- `no_silent_catch` takes a call of the `log` getter, the new name of `logan`, as the handling of an error; `services_only_import` and `use_format` know `package:fiber_log/log.dart`, the new name of `package:fiber_log/logan.dart`.
- `services_only_import` and `use_format` know logan by its new package name, `fiber_log`, in place of `fiber_logan`: `package:fiber_log/logan.dart` and `package:fiber_log/write.dart` are reported as before.
- `services_only_import` reports `package:fiber_logan/write.dart` too, which it allowed: in an app, only a provider writes logs, with the `logan` getter of `ProviderNotifier`, so a view or a helper that imports the writing of logan to log on its own is reported.
- Builds on `fiber_lint_foundation`, in `packages/lint`, the new name of `fiber_common_lints`: the shared rules and the `Lint` model are the same.
- `services_only_import` reports `fiber_analytika_services` and `fiber_analytika_foundation` in place of `fiber_analytika` and `fiber_analytika_d`, which they replace. `fiber_analytika_app`, the capture that `fiber_app` brings, is not reported by this rule.
- `services_only_import` reports `fiber_network_media_services`, the services side of the media of the network: listing, counting and clearing what the app keeps belongs to a service.
- `services_only_import` no longer lists `fiber_service_core`, which is merged into `fiber_services`, already listed: the device and the preferences, now under `package:fiber_services/src/device/` and `package:fiber_services/src/preferences/`, are still reported.
- `services_only_import` no longer lists `fiber_preferences`, which is merged into `fiber_service_core`, still reported.
- The rules about provider recognize its classes under `package:fiber_app/src/state/`, and the formatting rules `Money` under `package:fiber_app/src/values/money/`, the paths of their libraries once `fiber_app` grouped its sources by family. What the rules report does not change.
- `services_only_import` no longer lists `fiber_jobs`, which is merged into `fiber_service_core`, still reported.
- `services_only_import` no longer lists `fiber_logan_d`, which is merged back into `fiber_logan`.
- The package moves from `packages/lints/app` to `fiber/app/lints`, nested in `fiber_app`. Its name, its rules and the name of the plugin, `fiber_app_lints`, do not change. It now holds the reading of assets and strings, formerly in `fiber_assets` and `fiber_strings`, under `lib/src/assets` and `lib/src/strings`, exported by `assets.dart` and `strings.dart` for the commands of `fiber_app`. It depends on neither Flutter nor `fiber_app`, and the CI checks that it reaches no package with build hooks.
- provider moved into `fiber_app`: the rules about provider recognize its classes in the libraries under `package:fiber_app/src/provider/`, in place of `package:fiber_provider/`. The example imports provider from `package:fiber_app/fiber_app.dart` and lists `fiber_app` under `dev_dependencies`, so it stays a package that is not an app and only gets the rules about provider.
- `services_only_import` is tested on `package:fiber_analytika/analytika.dart` and `package:fiber_analytika/testing.dart`, imported or exported: `fiber_app` no longer exports `fiber_analytika`, so the whole package stays on the services side, and its doc says so.
- `services_only_import` also reports the libraries of `fiber_daemon`: the device is read by the services alone, through the `daemon` getter of `ServiceImpl`, and `fiber_app` no longer exports it.
- `stateless_view` no longer lists `web`, `application` and `software` among the hooks of a provider, which provider removed with its system API. The test stub of the provider API follows the same removal.
- `services_only_import` also reports the libraries of `fiber_analytika`, which keeps, reads and deletes the analytics: an app gets the part it may use from `fiber_app`. `fiber_analytika_capture`, the capture of the app, is not reported.
- `services_only_import` also reports the libraries of `fiber_logan_d`, the tables of the logs, which only logan reads.
- The registrations that `unremoved_listener` matches use `Parity` of `fiber_parity`; what the rule reports is unchanged.
- `services_only_import` no longer lists `fiber_preferences_d`, merged back into `fiber_preferences`, which it still reports.

## 1.0.0

- `unused_asset`: a file of `assets/` that no code of `lib/` uses is reported on `lib/main.dart`, with its path; `fiber assets clean` deletes them.
- `unused_route`: a view that no file of `lib/` opens through `context.navigator` or `AppLocations` is reported, the view the app starts on aside.
- `constants_at_top`: in a view, a widget of `widgets/` or a provider, the top-level constants come right after the imports, before any class, enum, extension or function. A quick fix moves them up, in their order.
- `unused_constant`: a public constant of a view, a widget or a provider that no code of `lib/` reads is reported, with a quick fix that removes it.
- `public_constant_used_locally`: a public constant of a view or a provider that only its own file reads is reported, with a quick fix that renames it `_name` in its file and its parts.
- `one_class_per_view` lets the constants of a view stay in its file.
- `one_widget_per_file` now allows private helpers next to the widget of a file of `widgets/`: classes, extensions, enums, mixins, functions, typedefs and constants. Only a second public declaration is reported, to be made private or moved to a file of its own.
- `unused_widget` shares its reading of `lib/` with the new constant rules; what it reports is unchanged.
- The quick fix of `disposed_after_await` writes `if (disposed) return;` on one line.
- **Breaking**: the plugin provider_lints (`fiber_provider_lints`) is merged into app_lints. Its rules, fixes, assist and example now live here with the same names; only the plugin name changes, so an ignore comment reads `// ignore: fiber_app_lints/stale_provider_read` and the opt-in rules are turned on under `plugins: fiber_app_lints: diagnostics:`.
- The rules of a Fiber app, those of common_lints and `services_only_import` only run in a package that depends on `fiber_app`; the rules about provider run wherever the plugin does, so the package of provider checks its own code with this plugin.
- The `Lint` model of common_lints takes `isOptIn`, for the two opt-in rules about provider.
- `view_callback_calls_provider` accepts constant arguments in the call of the provider: literals, enum values and `const` values.
- `state_computed_in_view` accepts the negation of a flag of the state, such as `!provider.state.isLoading`, and a fallback written once and for all, such as `provider.state.error ?? ''`.
- `view_without_loops` also reports loops in disguise: `map`, `expand`, `forEach`, `fold`, `reduce` and `where` on a list, and `List.generate` and `Iterable.generate`.
- A file of a `widgets/` folder is never read as a view, even when its name ends with `_view.dart`; `view_naming` no longer reports a widget named `...View` there.
- `disposed_after_await` checks the callbacks that run later (`then`, `catchError`, `whenComplete`, `timeout`, `Timer`, `Future.delayed`, `scheduleMicrotask`), and its quick fix adds the check inside them.
- `simple_provider_state` keeps a `final` `List`, `Set` or `Map` changed in place.
- `state_service_read` reports a whole service given by the state, an extension or a public member of the provider.
- `no_hardcoded_text` leaves alone the callbacks named after a key, an id, a tag or a route, such as `keyOf`.
- `no_hardcoded_asset` reports a path behind `./` or `/`.
- `navigation_in_init_state` follows the methods of the provider that `initState` calls, checks the mixins of a provider, reports a cascade once, and leaves alone what runs after the first `await`.
- `load_in_constructor` leaves `late` fields alone, reports a cascade once, and no longer reports `unawaited` of a variable.
- The quick fixes of `navigation_in_init_state` and `load_in_constructor` move the comments above the statement, write an `async` hook for a statement that awaits, add the statement before a trailing comment of the hook, and are not offered when the statement calls a local function or the hook ends with `return`.
- `provider_member_order` checks abstract providers too, and names setters in its message.
- `provider_parameter_name` leaves alone a list with two providers.
- `unused_provider_member` checks the extensions without a name on the provider.
- `one_provider_per_feature` no longer counts a part of the provider as another provider.
- `view_provider_pair` leaves alone an abstract provider shared by several features.
- `notify_after_write` sees writes inside a model of the state, follows closures run on the spot and the listeners of private helpers, and leaves alone the controllers of the state and other objects of the class of the state.
- `useless_notify` accepts a private helper that only notifies, a notify in an `await for`, and no longer takes a read such as `contains`, or a local named `state`, for a change.
- `disposed_after_await` follows the helpers of the file and `super.notifyListeners()`, reads a `!disposed` in the condition after the `await`, and its quick fix keeps a comment with its line.
- `widget_in_provider` checks private and unnamed extensions on the state and the mixins of the provider.
- `state_holds_data` reports a `Completer` and leaves generated files alone.
- `simple_provider_state` keeps a controller created with the state `final`.
- `no_silent_catch` no longer takes a local or another object of the class of the state for the state.
- `controller_disposed_by_provider` checks the controllers kept in a field of the provider itself.
- `state_computed_in_view` no longer reports a `?:` or a test against `null` that picks what to show, as `if`, `switch` and `?:` stay in a view; a comparison inside still is. It only checks views, widgets of `widgets/` and their parts.
- `view_callback_calls_provider` accepts the values of the closures around a callback, such as the `index` of an `itemBuilder` or the context of a `Builder`.
- `unused_view_parameter` reads the parts of the library and the initializers of the constructor.
- `provider_builder_in_view`, `provider_outside_view`, `controller_in_view` and `stateless_view` treat a part of a view (or of a provider) as the view (or the provider); `provider_builder_in_view` also reports a tear-off.
- `no_service_in_view` reports `Services` read outside a widget in a view file or a `widgets/` file.
- `one_class_per_view` names the file to move the declaration to, such as `widgets/sync_result_tile.dart` for `_SyncResultTile`.
- `unused_widget`: an `export` counts as a use only when it names the widget's own file, through a relative or a `package:` URI.
- `callback_naming` also reads the fields of a mixin `on` a widget.
- `no_hardcoded_text` reports a text turned by a `String` method, such as `'tasks'.toUpperCase()`, and leaves generated `*.g.dart` files alone.
- `no_hardcoded_asset` leaves alone the URI of an `import`, `export` or `part`.
- `app_layout`: in `assets/`, reports only a CSV file that is a table of texts (`group;id;...`), not a CSV of data.
- `no_comment_in_app` keeps `TODO`, `FIXME`, `HACK` and `UNDONE` in `///` comments and block comments.
- `literal_family_in_enum`: in the other files of a screen, counts only constructors (`Id.named`, also through an import prefix), not static methods such as `Id.parse`, and skips generated files; a link loop in `widgets/` is read once.
- `widget_in_provider`: a provider and its state never give a widget, a color, an icon or a style; only `<State>Extension` does. `state_holds_data` no longer reports widgets, which this rule now covers.
- `notify_after_write`: a provider that writes a field the view shows calls `notifyListeners()` after it.
- `useless_notify`: a `notifyListeners()` with nothing written in the state before it is reported.
- `disposed_after_await`: a provider checks `disposed` after an `await` before it writes its state or notifies, with a quick fix that adds `if (disposed) return;`.
- `navigation_in_init_state`: a dialog, a snackbar or a navigation started in a provider's `initState` is reported, with a quick fix that moves it to `ready`.
- `load_in_constructor`: a `Future` started in a provider's constructor or field values is reported, with a quick fix that moves the statement to `initState`.
- `unused_widget`: a public widget of a `widgets/` folder is used by another file of `lib/`; a use in the tests, a comment or a string does not count, an `export` of its file does.
- `callback_naming`: a callback of a widget, a field of function type that gives nothing back, is named `on<Event>`.
- `no_hardcoded_text` also reports a text returned by a callback that a widget shows, such as the error of a `validator`.
- `controller_in_view`: the message reads "an AnimationController", and for a controller that asks for a `vsync`, the correction names `with ProviderTickerMixin<State>`.
- `use_format` leaves alone what a `logan` call writes: a log is for the developer.
- `no_comment_in_app` leaves alone the instructions of tools and people, which its quick fix no longer removes: `// ignore:`, `// ignore_for_file:`, `// @dart=`, `// dart format`, `// coverage:ignore-`, and `TODO`, `FIXME`, `HACK` and `UNDONE` with the lines indented under them.
- `unused_string`: a row of `lib/src/common/strings.csv` that no code of `lib/` reads is reported on `lib/main.dart`, with its key and its line; the quick fix removes the row and writes `lib/gen/strings.g.dart` again.
- `repeated_string`: every use of a text that another row also holds, the same in every language, is reported; the quick fix moves the rows to one row of `common`, renames every use in `lib/` and `test/`, and writes `lib/gen/strings.g.dart` again.
- `unused_provider_member`: the reads through the parameter of a `select`, `builder` or `childBuilder` callback of `Provider` and `ProviderBuilder`, whatever its name, and through a parameter typed as the provider, count as reads of a view.
- A folder named `widgets` above `lib/` no longer makes every file of the project a widget of a screen, in every rule that reads the `widgets/` folders.
- `context_in_provider_field`: also reports a context kept inside a list, a record, a function's return value, a subtype of `BuildContext`, or a field of a mixin or base provider of the file.
- `controller_disposed_by_provider`: follows the helpers `dispose` calls, accepts `this.state.x.dispose()`, and checks lists, maps and records of controllers and controllers of the state's mixins; clearer correction message.
- `no_silent_catch`: accepts a `logan` behind an import prefix, the other ways of writing the state (`this.state`, `++`, `add`, `[]=`) and helpers that log or write the state; checks part files of a provider.
- `provider_member_order`: recognises hooks without `@override` or with a prefixed one; reports a named constructor on its full name.
- `state_holds_data`: also reports `Widget` itself, `Function`, `FutureOr`, records, subtypes of `BuildContext`, type parameters bound to them, and fields of the state's mixins and base classes.
- `provider_file_name`: suggests `http_client_provider.dart` for `HTTPClientProvider`, and drops a leading underscore.
- `provider_naming`: no longer reports in a file named only `_provider.dart`.
- `provider_service_field`, `state_service_read`: handle a prefixed import of the generated `Services`. `state_service_read` also reports tear-offs and cascades of a service, and no longer reports calls on a `.value`. `provider_service_field` also checks extensions of a provider and accepts reads passed to `this(...)`.
- `provider_parameter_name`: reports parameters whose type parameter is bounded by a provider.
- `state_in_provider_file`: ignores states declared in another package.
- `state_types_in_provider_file`: ignores generated `*.g.dart` types, and checks types inside records and function types.
- `simple_provider_state`: counts state writes in part files.
- `provider_state_extension`: reports extensions of a state outside its provider's file, and a second unnamed extension.
- `unused_provider_member`: views are parsed, which covers cascades, local variables, null-aware access and static reads. Private members are counted by resolved element across all library units. Overrides without `@override` are skipped.
- `view_callback_calls_provider`: also checks closures kept in variables or given through `?:`, and parts of a view; accepts `{ return provider.x(...); }`.
- `view_primitive_parameters`: leaves private widgets of the view file alone; the message reads "of type"; checks parts of a view.
- `view_without_async_builder`: reports builders written through a typedef, a subclass or a constructor tear-off, and in parts of a view.
- `view_without_methods`: reports local functions and members of mixins, extensions, extension types and enums of a view file; `@override` only exempts real overrides; checks parts of a view.
- `view_naming`: the correction for a `...View` widget outside a view file also offers dropping `View`, and handles acronyms.
- `widget_builder_block_body`: reports widgets of a generic type; the quick fix keeps comments.
- `controller_in_view` and `provider_builder_in_view`: also reported through a `typedef` and `.new(...)`; `controller_in_view` also through a tear-off.
- `navigation_in_widget`: also reports `navigator` read in an extension of `BuildContext`.
- `provider_outside_view`: also reports a provider used through a `typedef`.
- `state_computed_in_view`: also reports computations on a variable or field that holds the state; no longer reports methods declared in the provider file or called on the provider.
- `stateless_view`: also reports `StatefulBuilder` in a view.
- `unused_provider`: a name in a comment or string of a view is no longer a use; names with `$` are handled; the correction names the view from the provider's file name.
- `unused_view_parameter`: only widgets are checked; reads from any declaration of the file count, view files included; redirecting factories are skipped.
- `app_layout`: an empty or comments-only file out of place is reported; a view or provider directly in `lib/src/features/` is reported; `.CSV` is found; a package without `lib/main.dart` is not read; links to parent folders no longer make it throw.
- `widget_in_widgets_folder`, `no_nested_feature`: only `lib/src/features/` is read; widgets in `lib/src/common/` are no longer reported.
- `navigator_view_annotation`: `@NavigatorView` through an import prefix or a typedef is recognised.
- `one_widget_per_file`: the `State` of the file's widget is allowed; `lib/gen/` and folders named `widgets` above the package are ignored.
- `one_class_per_view`: declarations in a part of a view are reported.
- `view_provider_pair`, `one_view_per_feature`, `no_nested_feature`: the diagnostic is on the class named after the file.
- `no_comment_in_app`: the license header is recognised with Windows line ends; the quick fix no longer throws on a comment at the start of a file and no longer leaves stray spaces.
- `literal_family_in_enum`: counts negative numbers and named constructors across the screen; a collection holding a variable is not a literal; a `widgets` folder above `lib/` no longer makes the rule read the whole project.
- `no_hardcoded_text`: reports texts built with `+` and in switch expressions; the message shows the text without its quotes.
- `no_hardcoded_asset`: reports adjacent strings once and paths written with `\`; the message shows the path without its quotes.
- `use_format`: reports `toString()` and `toStringAsPrecision` of a formatted value, and values reached through a chain such as `date.day.toString().padLeft(2, '0')`.
- `fiber_imports_only`: checks the URIs of conditional imports and refuses `file:` and other schemes.
- `use_typed_navigation`: reports tear-offs such as `Navigator.of(context).pop`; leaves generated files alone.
- `no_service_in_view`: reports `Services` read in a mixin or an extension of a view, or through a typedef; a prefixed `Services` given to a provider is no longer reported.
- `app_layout`, an error: a view or a provider outside `lib/src/features/`, a file of `lib/` outside `main.dart`, `gen/`, `src/common/` and `src/features/`, a CSV file of the texts anywhere other than `lib/src/common/strings.csv`, or no CSV file there, is reported.
- **Breaking**: the package app_lints is renamed fiber_app_lints: import `package:fiber_app_lints/...` and declare `fiber_app_lints` in the pubspec. No class changes its name.
- First version: the `app_lints` plugin, turned on by `package:fiber_app/lints.yaml`, which checks the rules of common_lints, `prefer_arrow_body` first.
- The rules of the app side: `no_hardcoded_text`, `no_hardcoded_asset`, `use_typed_navigation`, `no_service_in_view` and `use_format`.
- The rules of the providers: `provider_file_name`, `provider_naming`, `state_in_provider_file`, `simple_provider_state`, `provider_state_extension`, `provider_service_field` and `state_service_read`.
- The rules of the views: `unused_provider`, `provider_outside_view`, `view_naming`, `stateless_view`, `state_computed_in_view`, `view_without_methods`, `view_callback_calls_provider`, `view_primitive_parameters` and `unused_view_parameter`.
- `unused_provider_member`: a public member of a provider or its state that no view reads, or a private one that its file never reads, is reported.
- `state_types_in_provider_file`: the enums and classes a state uses are declared in the file of its provider, above the state.
- `provider_parameter_name`: a parameter that holds a provider is named `provider`.
- `provider_member_order`: a provider holds its fields, constructor, hooks, public getters, public methods and private members, in that order.
- `no_silent_catch`: a `catch` of a provider logs the error with `logan`, writes it in the state, or throws it again.
- `context_in_provider_field`: a provider takes a `BuildContext` as a parameter, never keeps it in a field.
- `state_holds_data`: a state holds data and controllers, never a widget, a `BuildContext`, a `Stream`, a `Future` or a function.
- `controller_disposed_by_provider`: the `dispose` of a provider disposes of every controller of its state.
- `view_without_loops`: a view has no `for`, `while` or `do`; an `if` or a `switch` that picks the widget to show stays in the view. It checks the parts of a view too.
- `view_without_async_builder`: a view and its widgets have no `FutureBuilder` or `StreamBuilder`.
- `controller_in_view`: a view and its widgets create no controller; it lives in the state of the provider.
- `navigation_in_widget`: a widget of `widgets/` navigates through a callback of its view.
- `no_comment_in_app` and its quick fix: the code of an app, its tests included, has no comment besides the license header.
- `unused_view_parameter` also reports the parameters a widget of `widgets/` never reads.
- `provider_builder_in_view`: a `ProviderBuilder` is used in a view only, never in a widget of `widgets/`.
- `one_widget_per_file`: a file of `widgets/` holds one widget, named after the file, and nothing else.
- `literal_family_in_enum`: values of one class written by hand several times in a file, or in a view and its `widgets/`, become the values of an enum of the provider.
- The `fiber_imports_only` rule: in `lib/`, an app imports `package:fiber_app/fiber_app.dart`, its own files, `package:services/services.dart` and a few `dart:` libraries, nothing else.
- The `widget_builder_block_body` rule and its quick fix: a function that returns a widget is a block with `return`, `=>` stays for calls and reads.
- The rules of the features: `one_class_per_view` (the file of a view holds the view alone), `one_view_per_feature` (one view per folder), `one_provider_per_feature` (one provider per folder), `view_provider_pair` (a view and its provider live together), `no_nested_feature` (a folder holds a feature or the folders of other features, not both), `navigator_view_annotation` (every view has `@NavigatorView`) and `widget_in_widgets_folder` (the other widgets of a feature live in its `widgets/` folder).

From provider_lints, merged in:

- `select_builder_mismatch` counts the methods of the app the builder calls, such as `p.format()`, and its quick fix adds them to `select`; a `select` that calls a method is analyzed instead of skipped.
- `stale_provider_read` reads the closures given to a collection method (`where`, `map`...) and called on the spot, follows a local alias of the notifier, and reports a `final` list or map read in the builder, which changes in place.
- The read chains of `stale_provider_read`, `select_builder_mismatch` and `prefer_provider_select` go through `!` and parentheses: `p.state.owner!.name` is a read of `name`.
- `select_mutable_object` checks map entries, `if`, `for` and spread elements of a collection literal, and `MapEntry`.
- `untyped_provider_builder` reports `context.read()` without a type argument.
- `unstored_subscription` reports a local subscription that nothing reads, and `.store(this)` drops the local.
- `unremoved_listener` counts the removals of the methods `dispose()` calls.
- `unguarded_notify` counts only a comparison of the field and the value made before the notify.
- `services_only_import` reports `fiber_database` and the URIs of conditional imports, with a message that is no longer only about logs.
- **Breaking**: the package provider_lints is renamed fiber_provider_lints: import `package:fiber_provider_lints/...` and declare `fiber_provider_lints` in the pubspec. No class changes its name.
- The rules read the positional parameters of the provider callbacks (`(context, provider, child)` and the others), as `package:fiber_provider` now passes them positional; the API stub of the tests follows.
- `services_only_import` (warning, on by default): an import or an export of a library of the services side of Fiber (`fiber_services`, `service_core`, `logan`, `preferences`, `jobs`), except `package:fiber_logan/write.dart`. An app built on `fiber_app`, which turns the plugin on, only writes logs; reading them belongs to its services package. The example shows it in `lib/services_only_import.dart` and now reports nine diagnostics.
- **Breaking**: the package caleb_lints is renamed provider_lints, in `packages/app/provider/provider_lints`, and follows the rename of caleb to provider: the plugin is `provider_lints` under `plugins:`, the rules are `stale_provider_read`, `prefer_provider_select` and `untyped_provider_builder` (the others keep their names), and the fixes are `provider.fix.*`.
First version for the current `provider` API (`Provider`,
`ProviderMulti2` ... `ProviderMulti6`, `ProviderBuilder`,
`ProviderBuilder.child`, `ProviderPaint`, `ProviderOpacity`,
`ProviderNotifier`, `Versioned`).

Rules:

- `stale_provider_read` (warning): mutable state read in the once-built
  builder of `Provider`, `Provider.value` and `ProviderMulti2` ...
  `ProviderMulti6` (every notifier parameter, `p1` ... `p6`), outside a
  `ProviderBuilder`.
- `select_builder_mismatch` (warning): the builder of `ProviderBuilder` /
  `ProviderBuilder.child`, or the painter of `ProviderPaint`, reads a value
  its `select` does not cover. Quick fix: complete `select` (as a list).
- `select_mutable_object` (warning, new): `select` returns a record (always
  changed: rebuilds on every notify), one of the application's mutable
  objects or a `Listenable` (same instance: never rebuilds), or a collection
  of those. Quick fix: turns a record literal into a list literal.
- `prefer_provider_select` (info): `ProviderBuilder` / `ProviderBuilder.child`
  / `ProviderPaint` without `select` whose builder only reads a few values.
  Lists, sets and maps are now suggested (they are compared by content).
  Quick fix and assist: add `select`.
- `untyped_provider_builder` (warning): `ProviderBuilder`, `ProviderPaint`,
  `ProviderOpacity` or `Provider` whose type argument fell back to
  `ChangeNotifier`.
- `unstored_subscription` (warning), `unguarded_notify` (lint, opt-in),
  `unremoved_listener` (lint, opt-in): unchanged.

`Versioned` values (application classes implementing `Versioned` of
`provider`):

- `select_mutable_object`: `Versioned` values and collections of them are
  accepted (compared by instance and version).
- `stale_provider_read`: a `Versioned` value read as a whole, even in a
  `final` field, is reported.
- `select_builder_mismatch` / `prefer_provider_select`: a `Versioned` value
  read by the builder must be selected (as a whole is fine); a `final`
  `Versioned` value of the notifier counts as a mutable member.

The API stub of the tests mirrors the new `provider` API (`listenTo`,
`Versioned`); the drift test now follows `part` files and leaves out
`debug_overlay.dart` like `debug.dart`.

Every generated `select` returns several values as a list `[a, b]`, never as
a record.

Removed with the APIs they checked (`StateView`, `ProviderState`,
`provider.watch`, `ProviderBuilder(provider:)`): `stale_state_read`,
`watch_builder_mismatch`, `watch_mutable_object` (replaced by
`select_mutable_object`), `prefer_state_view`, the "Use StateView" fix and the
"Wrap with provider.watch" assist. A removed rule left under `diagnostics:` is
silently ignored by the analysis server.

The rules name the classes of `provider` they recognize through a `ProviderClass`
enum instead of string literals, and find the class a widget creates with one
lookup (`createdProviderClass`) instead of comparing it with each name in turn.
`isProviderClass` takes a `ProviderClass`, `createdProviderClass` replaces
`isScopeWidget`, and the unused `isProviderType` and `isProviderNotifierMember` are
removed. The diagnostics are unchanged.

The API stub of the tests mirrors the typed API of `provider`: the
`ProviderSelector`, `ProviderBuilderCallback` and `ProviderChildBuilderCallback`
typedefs, the `ProviderSetupError` errors and the `DisplayId` and `TimeZoneId`
extension types.

The API stub drops `MemoryPressure` and `SystemMemory.pressure` and `isLow`,
removed from `provider`. The drift test follows the `export` directives into
`daemon` as well, since `provider` now re-exports the enums of `daemon` instead
of declaring its own; the stub mirrors them, `MeasurementSystem.ofRegion`
included.

An app enables the plugin with `include: package:fiber_app/lints.yaml`:
provider ships `lib/lints.yaml`, which declares this plugin, and the analyzer
accepts a plugin declared in an included file. The app needs no `plugins:`
block, except to change the rules.
- The rules read the named parameters of the provider callbacks (`({required context, required provider, required child})` and the others), as `package:fiber_provider` now passes them named; the API stub of the tests follows. Internal helpers with two or more parameters take them named.
