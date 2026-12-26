## 6.0.0

### Breaking changes

| Removed or renamed | Replacement |
|---|---|
| `StringsLocation` and `StringsLocation.path` (`package:fiber_app_lints/strings.dart`) | the top-level constant `stringsCsvPath` |
| `UnusedCode.find(includeTest:)` (`package:fiber_app_lints/code.dart`) | `UnusedCode.find(isTestIncluded:)` |

* `stringsCsvPath` is the place of the CSV file of the texts, `lib/src/common/strings/strings.csv`: `File(p.join(app.path, stringsCsvPath))`. A class with one constant is no type of its own.
* `UnusedCode.find(package: path, isTestIncluded: true)` counts the files of `test/` as users, as `includeTest: true` did.
* The provider analysis of the listener loops adds the keys a member writes with one `_add(keys)`.

### Dependencies

* Raises `fiber_lint` to `^1.6.4`. The package turns on the rules of the naming guide in its own `analysis_options.yaml`, `no_watch_word`, `no_scoped_verb`, `root_selectors`, `initialized_flag` and `no_open_word`, with the other rules of fiber_lint, and follows them.
* Raises `fiber_parity` to `^3.0.0`: the string keys, variables and listener registrations write their fields with `props.value(name: ..., value: ...)`. Their equality is unchanged; their `toString` escapes quotes and control characters.

## 5.2.1

* `no_comment_in_app` still checks a file that starts with the notice of generated code, such as a theme file fiber forge writes, and reports a comment under that notice: only the `.g.dart` parts are left alone, as before.

### Dependencies

* Raises `fiber_lint` to `^1.5.0`: the rules leave alone every file that a generator writes, not only the `.g.dart` parts, and the fix command reports a failure of `dart format`.

## 5.2.0

* The rules and the quick fixes are built on the base types of `fiber_lint`: a rule names itself after the code it reports, and a quick fix declares how far it applies and the edits it makes to its file. The names, the codes, the messages, the places reported and the edits of every rule and quick fix stay the same.
* `TextName`, `RawLogCall` and the quick fix `WriteNameInSnakeCase` come from `fiber_lint`, which `fiber_services_lints` shares.

### Dependencies

* Raises `fiber_lint` to `^1.4.0`.

## 5.1.1

* Requires `fiber_lint` 1.3.0 and `fiber_parity` 2.0.0 or later, their latest versions. The string keys, variables and listener registrations the rules compare follow the equality of fiber_parity 2.0.0, which differs from 1.x only for NaN map keys, sets and maps with an equality of their own, and an `int` against a `double` past 2^53; none of them holds such values, so no report changes.

## 5.1.0

Follows `fiber_app` 9.0.0, which removes `ThemeFont`: a style of text is the `style` of a `Font`.

* `no_hardcoded_theme_value` reports a `Font` of `fiber_app` written in a view or a widget, such as `const Font(size: 13, ...).style`, as it reported a `ThemeFont`, and a `Font` of each platform in a `MobileValue` or a `DesktopValue` once per `Font`. The detection of `ThemeFont` is removed.

## 5.0.0

Follows `fiber_app` 8.0.0, which drops `dart run fiber_app:theme_clean` and no longer reads a CSV file of the texts at `lib/src/common/strings.csv`, where apps kept it before `lib/src/common/strings/strings.csv`.

### Breaking changes

* Removes `StringsLocation.formerPath`, `StringsLocation.move` and `StringsLocation.formerMessage`: `StringsLocation.path` is the only place of the CSV file of the texts.
* `app_layout` reports a CSV file at `lib/src/common/strings.csv` like any other CSV file of `lib/`, with `lib/src/common/strings/strings.csv` as its correction, and reports the missing CSV file of the texts even when one is left there. `AppLayout.formerStrings` and `AppLayout.formerStringsPlace` are removed.
* Removes `UnusedThemeValues.remove` and `UnusedThemeValue.removed`, which only `fiber_app:theme_clean` used: `package:fiber_app_lints/theme.dart` lists the values of the theme no file reads, and fiber forge writes the theme.

### Dependencies

* Raises `fiber_lint` to `^1.2.10`.

## 4.0.1

* Every Dart file starts with the full Fiber copyright header followed by a blank line.

## 4.0.0

Drops what served `fiber_app` 6: an app reaches Fiber through the entry library of its family, `package:fiber_app/mobile.dart`, `package:fiber_app/desktop.dart` or `package:fiber_app/web.dart`, and its theme lives in `lib/gen/theme/`.

### Breaking changes

* Removes `theme_of_project_family`, which checked the theme libraries `package:fiber_app/theme/<family>.dart` of `fiber_app` 6. `family_entry_import` checks the entry libraries the same way, and `FamilyEntryImport.families` lists the families.
* `fiber_imports_only` reports `package:fiber_app/fiber_app.dart` and `package:fiber_app/theme/<family>.dart`. Its correction always names the entry library of the family of the app, or `package:fiber_app/mobile.dart` when the `pubspec.yaml` names none.
* `FiberImportsOnly.libraryToImport` takes the family alone, `FiberImportsOnly.fiberApp` is removed, and `allowedSdk` and `allowedPackages` are lists.
* `theme_in_gen` no longer reports a `lib/src/common/theme/` folder on `lib/main.dart`, and `app_layout` no longer reports a file in it: `ThemePart.formerFolder`, `ThemeInGen.main`, `ThemeInGen.hasFormerFolder`, `AppLayout.formerTheme` and `AppLayout.formerThemePlace` are removed. The correction of `theme_in_gen` says to change the theme in fiber forge.
* `services_only_import` names only the entry library of the family in its correction.
* The strings files that `dart run fiber_app:strings` generates show `App`, the root widget of `fiber_app` 7, in their docs, in place of `AppRoot`.

## 3.1.0

Prepares for `fiber_app` 7.0.0, which replaces `package:fiber_app/fiber_app.dart` and the theme libraries `package:fiber_app/theme/<family>.dart` with one entry library per family: `package:fiber_app/mobile.dart`, `package:fiber_app/desktop.dart` and `package:fiber_app/web.dart`, each with the root widget of its family, `App`, `Desktop` or `Web`, and its theme.

* Adds `family_entry_import`, an error on an import or an export of the entry library of another family than the one written under `fiber: family:` in `pubspec.yaml`, such as `package:fiber_app/desktop.dart` in a mobile app, so a mobile app cannot use `Desktop` or `Web`. A file that imports two different entry libraries always has one of another family, which is reported. Its quick fix writes the entry library of the family of the app in place of the other one, or removes the other one when the file already imports the right one the same way. An app whose `pubspec.yaml` names no family, or one Fiber does not know, is not reported.
* `fiber_imports_only` accepts the three entry libraries, and still accepts `package:fiber_app/fiber_app.dart` and the theme libraries. Its correction names the entry library of the family of the app once the file imports an entry library, and `package:fiber_app/fiber_app.dart` otherwise.
* The strings files that `dart run fiber_app:strings` generates import `Currency`, `BaseStringsDelegate`, `Format` and `TaggedLanguage` from `package:fiber_app/strings.dart`, the library of `fiber_app` 7 that is the same for every family, in place of `package:fiber_app/fiber_app.dart`: `FormatLibrary.fiberApp` names it. A generated strings file then needs `fiber_app` 7. `fiber_imports_only` accepts this library, and `family_entry_import` does not report it.
* `services_only_import` names the entry library of the family in its correction, besides `package:fiber_app/fiber_app.dart`.
* `theme_of_project_family` is unchanged: it keeps checking the theme libraries of `fiber_app` 6.

## 3.0.0

Follows `fiber_app` 7.0.0: fiber forge generates the theme of an app in `lib/gen/theme/`, one `<part>.g.dart` file for each part and `theme.g.dart` for `Theme`, and the widgets of the app in `lib/gen/widgets/`, each built on a raw widget of `fiber_app` with a private style of its own.

* **Breaking**: removes the rules that checked a theme written by hand, which the generator of fiber forge now guarantees and which never run on a generated file: `theme_file_classes`, `theme_class_naming`, `theme_class_shape`, `theme_value_getter`, `theme_value_type`, `theme_color_groups_linked`, `theme_color_light_dark`, `theme_font_style`, `theme_scale_name_not_value`, `theme_scale_order`, `theme_parts_complete`, `theme_override_only_required`, `no_logic_in_theme` and `no_platform_value_in_theme`, with their quick fixes. An `analysis_options.yaml` that still names one of them under `diagnostics:` can drop the line.
* **Breaking**: removes `stale_generated_widgets`: fiber forge writes the widgets again from the design of the project, and `fiber doctor` checks its version.
* **Breaking**: `theme_files_in_common_theme` becomes `theme_in_gen`, an error on a class that extends a part of the theme of `fiber_app`, such as `BaseColors` or `BaseTheme`, written outside `lib/gen/theme/`, and on `lib/main.dart` while a `lib/src/common/theme/` folder is left. `fiber migrate` moves the theme.
* **Breaking**: `ThemePart` reads the theme in `lib/gen/theme/`, its files named `<part>.g.dart`, and no longer knows the styles of the widgets, `Surfaces`, `Buttons`, `Switches`, `Checkboxes`, `Radios` and `SegmentedControls`, which `fiber_app` 7.0.0 removes.
* Adds `gen_imports_src`, an error on an import or an export of a file of `lib/src/` by a file of `lib/gen/` of the same package, written as `package:` or as a relative path: `lib/src/` reads `lib/gen/`, never the other way round.
* Adds `raw_widget_in_app`, a warning on a raw widget of `fiber_app`, such as `RawButton`, built in the code of an app whose `lib/gen/widgets/` declares the widget of the same name without `Raw`, such as `Button`. A raw widget the app has no widget for is not reported. It has no quick fix: the generated widget takes the variants of the design rather than the styles of the raw one.
* `app_layout` lists `lib/gen/theme/` and `lib/gen/widgets/`, and reports a file left in `lib/src/common/theme/`, which `fiber migrate` moves to `lib/gen/theme/`.
* `theme_static_access`, `no_hardcoded_theme_value` and their quick fixes read the theme in `lib/gen/theme/`, and import `theme.g.dart`.
* `UnusedThemeValues`, which `fiber theme unused` and `fiber theme clean` call through `package:fiber_app_lints/theme.dart`, reads the theme in `lib/gen/theme/`; its API is the same.

## 2.14.0

* Adds `events_in_app`, a warning on the events between services, which come with `fiber_services` 6.0.0: the app neither sends nor listens to them. An `@Event`, `EventsWriter`, `EventStream`, `EventName`, `EventHub`, `FakeEvents`, a `listen` or `send` on an event, or an import of a `gen/events/` file is reported outside the tests. An event goes from one service to the others; a service that listens to one keeps what it learns in an `Observable` of its contract, which a provider reads.

## 2.13.0

* Adds `provider_depends_on_provider`, a warning: a provider is created by the view of its own feature only. A provider created inside the file of another provider, or by the view of another feature, is a second copy that listens to the services again and holds another state; the provider that depends on another one receives it, read with `context.read` and followed with `listenTo`, or reads the observable of its service.
* Adds `provider_domain_logic`, a warning without a quick fix: a rule of the business computed in the file of a provider, one warning for each function, method or getter. A `RegExp` anchored at both ends (a validation pattern), two functions of `dart:math` among `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `atan2`, `sqrt`, `pow`, `exp` and `log` (a formula), a loop with two compound assignments next to a `%` by a number (a checksum), or a comparison or a computation with a constant named after money (a price). The message names the service it moves to: the one whose folder declares the types the function reads, or else the services the provider reads. A ratio for a bar, a `Format`, a count, `math.min`, `math.max` and a `RegExp` that splits a text are not reported.
* Adds `duplicate_widget_across_features`, a warning: a widget of a `widgets/` folder that another feature holds too, with the same code once the names it declares are set aside, or with 80 % of the same chains of constructors when its `build` calls six at least. The widget moves to `lib/src/common/widgets/`. The widgets of the features are read again only when one of their files changes.
* Adds `displayed_enum_literal`, a warning: the `name`, the `toString()`, the interpolation or a `String` field of a value of an enum of the app or of its `services` package that reaches a text of a widget, or a `String` getter of the public extension of a state. A key, an id, a log, an event, a comparison, a call to a service, a getter that computes its text and an enum of another package are not reported.
* Adds `lazy_list_for_dynamic_data`, a warning: the `children` of a `ListView`, or of a `Column` that is the list itself (returned by `build` or a builder, or the child of a `SingleChildScrollView`), built with `.map` or a `for` from a collection whose size the code does not fix. The values of an enum, a literal, a constant, a collection cut by `take` with a constant, and a `Row` are not reported.
* `app_layout` lists `lib/src/common/widgets/`, where the widgets the features share live.

## 2.12.0

Each method of a provider, and each closure that runs later, is read path by path, through `if`, `switch`, `try`, `return`, loops and `await`, and through the members of the file it calls, to find the notifies that tell the view nothing new.

* Adds `duplicate_notify`, a warning with a quick fix that removes the notify: a `notifyListeners()` with nothing changed since the previous one, or one that a later notify always follows before any `await`. The view is built once per frame with the last state, so two notifies with no `await` in between are one rebuild; a notify before an `await`, such as the one that shows a loader, is kept.
* Adds `notify_in_loop`, a warning with a quick fix that moves the notify after the loop: a notify, or a call to a member that notifies, that a `for`, a `while`, a `do` or a `forEach` runs on every turn with no `await` in between. A notify followed by `return` or `break` is left alone.
* Adds `notify_in_dispose`, a warning with a quick fix that removes the notify: a notify, or a call to a member that notifies, in the `dispose` of a provider.
* Adds `listener_feedback_loop`, a warning: a listener added with `listen`, `addListener` or `listenTo` that always writes the source it listens to, two listeners that always write each other's source, or a listener of the provider itself that notifies. A write behind a condition is not reported.
* `useless_notify` leaves a notify right after another one to `duplicate_notify`, so it gets one diagnostic.

## 2.11.0

* `select_builder_mismatch` compares the whole call of a method read on a state that a `select` cannot return, such as `provider.state.labelAt(index)`: a `select` of `provider.state.inCartAt(index)` no longer covers `labelAt(index)` and `priceAt(index)`, which are reported. A method that reads one entry by its name, `xxxAt(index)` or `xxxOf(key)`, is covered by a `select` that returns the list, the map or the count it reads on the same value, such as `provider.state.count` for the rows of an `itemBuilder`, `provider.state.errors` for `errorOf(CheckoutField.name)`, so a footer in last position needs nothing more. When an entry read with the `index` of an `itemBuilder` is not covered, the correction adds the count, never `select: (p) => p.state`, which `select_mutable_object` refuses. The `final` controllers and focus nodes of a state are never asked for.
* `disposed_after_await` follows a check of `isDisposed` made by a method or a getter of the provider that gives `true` when it is disposed, such as `if (_isStale(generation)) return;`; knows that a loop whose `await` is followed by `if (isDisposed) return;` starts again checked; no longer reports the call of `await _save()` that runs before its own `await`; and leaves alone a call of a member that starts with `if (isDisposed) return;`, from a callback that runs later as well.
* `stale_provider_read`, and the other rules that tell a value that never changes, read a getter written by hand that only reads `final` fields of its object, and the getters and methods such as it, as a `final` field: `provider.state.amount`, computed from `final int amountCents`, is no longer reported in `Provider.builder`.
* `view_primitive_parameters` accepts an extension type on a `String`, a number, a `bool` or an enum, such as `extension type const TaskId(int value)`, as the navigator recommends.
* `use_format` leaves alone the text the user then edits: the `text` of a `TextEditingController` or of a `TextEditingValue`, a text written to `controller.text`, and the `initialValue` of a field.
* `repeated_string` first proposes to read the string that already says it, the row of `common` when there is one, or the other row, and only then to move the rows to `common`.
* Adds `one_member_abstracts_outside_logs`, which takes the place of the `one_member_abstracts` of Dart: an abstract class with one method is still reported, but not a group of log messages annotated with `@Log`, which may hold one message.
* Depends on fiber_lint 1.2.9, whose `boolean_name_is` accepts the words of a domain that start like a negation, such as `isUnread`.

## 2.10.0

Every name written as text is in snake_case, and the build writes the Dart members it gives in lowerCamelCase.

* Adds `log_name_format`, a warning with a quick fix: the `tag` and the `name` of a `@Log` are in snake_case, as fiber_log 3.0.0 requires. The fix writes them in snake_case; the getter on `log` stays the same. The entries written before keep their old tag.
* Adds `analytika_id_name_format`, a warning without a fix: the name of an `AnalytikaId` is in snake_case, such as `AnalytikaId('save_task')`. The analytics keep the taps and the errors under the id, so a new id starts a new series and the rows recorded before stay under the old one: the message says so, and the id is changed by hand.
* Adds `requireKeysInSnakeCase`, which refuses a group or an id of a strings file that is not in snake_case, such as `signIn` or `sign-in`, with an `InvalidKeyName` whose message gives the snake_case form, and `keysInSnakeCase`, which rewrites them. fiber_app 6 calls both, in its build of the strings and in its `fix`. The getter is the same for both forms (`S.auth.signIn`), so no code changes. `StringTable.parse` still reads either form.

## 2.9.0

* Adds six warnings for the helpers of `fiber_app` 6.1.0 for values that may be `null`, each with a quick fix that `dart run fiber_app:fix` applies to a whole package. They only run in a file that sees the helpers, through `package:fiber_app/fiber_app.dart`.
  * `use_or_empty`: `text ?? ''` and `list ?? const []` become `text.orEmpty` and `list.orEmpty`. Any other fallback stays, and so does `?? []` without `const`, which gives a list that can be added to.
  * `use_or_zero`: `count ?? 0` and `ratio ?? 0.0` become `.orZero`, on an `int?` or a `double?`.
  * `use_null_or_empty_check`: `text == null || text.isEmpty`, `text?.isEmpty ?? true` and their opposites become `isNullOrEmpty` and `isNotNullOrEmpty`, on a text or a list.
  * `use_blank_check`: `text.trim().isEmpty` becomes `text.isBlank`, and `text == null || text.trim().isEmpty` becomes `text.isNullOrBlank`, with their opposites.
  * `null_aware_helper_chain`: `task?.title.orEmpty` is `null` when `task` is, since `?.` skips the rest of the chain; the fix writes `(task?.title).orEmpty`.
  * `unnecessary_null_helper`: `title.orEmpty` on a `String` becomes `title`, `title.isNullOrBlank` becomes `title.isBlank`, and so on.
* A check stays as it is when the code after it reads the value as one that cannot be `null`, since the helpers do not tell Dart that it is not. After `?.`, the fixes of `use_or_empty` and `use_or_zero` wrap the chain: `task?.title ?? ''` becomes `(task?.title).orEmpty`.

## 2.8.0

* The styles of the generated widgets, `Surfaces`, `Buttons`, `Switches`, `Checkboxes`, `Radios` and `SegmentedControls`, live in `lib/gen/widgets/styles/<name>.g.dart`, where fiber forge generates them from the values of the theme, and `Theme` no longer holds them. `ThemePart` gives their new path, `ThemePart.styles` lists them, and `ThemePart.optional` keeps only the springs.
* `theme_file_classes` reports a style left in `lib/src/common/theme/`, such as `buttons.dart`, and says where fiber forge now writes it; `fiber forge` moves it. `theme_class_shape` reports a `static const` style in `Theme`.
* The generated styles are read by no rule: `theme_static_access` leaves `const Buttons()` alone, `stale_generated_widgets` compares the surfaces only when `Theme` still holds them, and `fiber theme unused` never lists a style.
* Adds `provider_depends_on_provider`, a warning: a provider is created by the view of its own feature only. A provider created inside the file of another provider, or by the view of another feature, is a second copy that listens to the services again and holds another state; the provider that depends on another one receives it, read with `context.read` and followed with `listenTo`, or reads the observable of its service.
* Adds `provider_domain_logic`, a warning without a quick fix: a rule of the business computed in the file of a provider, one warning for each function, method or getter. A `RegExp` anchored at both ends (a validation pattern), two functions of `dart:math` among `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `atan2`, `sqrt`, `pow`, `exp` and `log` (a formula), a loop with two compound assignments next to a `%` by a number (a checksum), or a comparison or a computation with a constant named after money (a price). The message names the service it moves to: the one whose folder declares the types the function reads, or else the services the provider reads. A ratio for a bar, a `Format`, a count, `math.min`, `math.max` and a `RegExp` that splits a text are not reported.
* Adds `duplicate_widget_across_features`, a warning: a widget of a `widgets/` folder that another feature holds too, with the same code once the names it declares are set aside, or with 80 % of the same chains of constructors when its `build` calls six at least. The widget moves to `lib/src/common/widgets/`. The widgets of the features are read again only when one of their files changes.
* Adds `displayed_enum_literal`, a warning: the `name`, the `toString()`, the interpolation or a `String` field of a value of an enum of the app or of its `services` package that reaches a text of a widget, or a `String` getter of the public extension of a state. A key, an id, a log, an event, a comparison, a call to a service, a getter that computes its text and an enum of another package are not reported.
* Adds `lazy_list_for_dynamic_data`, a warning: the `children` of a `ListView`, or of a `Column` that is the list itself (returned by `build` or a builder, or the child of a `SingleChildScrollView`), built with `.map` or a `for` from a collection whose size the code does not fix. The values of an enum, a literal, a constant, a collection cut by `take` with a constant, and a `Row` are not reported.
* `app_layout` lists `lib/src/common/widgets/`, where the widgets the features share live.

## 2.7.0

* Adds `navigator_view_name_format`, a warning with a quick fix: the `name` of a `@NavigatorView` is written in snake_case, starting with a letter, like the name of a `@Job`, such as `@NavigatorView(name: 'cart_review')`. The build of `fiber_app`, from its next major version, writes it in lowerCamelCase wherever it becomes Dart code (`context.navigator.cartReview()`, `AppLocations.cartReview()`) and in kebab-case in the path (`/cart-review`), so the quick fix changes neither the code that opens the view nor its path. A name in camelCase, PascalCase or kebab-case, with two underscores in a row or one at the end, starting with a digit, or giving a reserved word of Dart (`switch`) is reported, with the name to write instead. `dart run fiber_app:fix` rewrites every name the fix can.
* `navigator_view_annotation` suggests the name in snake_case: `@NavigatorView(name: 'add_task')` for `AddTaskView`.
* `fiber code unused` reads the name of a view in snake_case as the member that opens it: `cart_review` is `context.navigator.cartReview()`.

## 2.6.0

* Adds `jobs_write_in_app`, a warning: an app only reads the jobs of fiber_services. `Jobs.enqueue`, `Jobs.cancel`, `Jobs.retry`, `Jobs.pause`, `Jobs.resume`, the `initialize` calls and `Jobs.dispose` are reported outside the tests; the screen calls a method of the service that owns the job, which writes through its `jobs`, as fiber_services 4.0.0 sets them. `Jobs.byId`, `Jobs.pending` and the other reads are left alone.

## 2.5.1

* Requires `fiber_lint` 1.2.8, whose fix command no longer writes two members of the same name in one pass, and which leaves alone the services of `fiber_web_services` with `fields_first`.

## 2.5.0

* Reads the files of the controls as parts of the theme, as `fiber_app` 5.0.0 adds them: `switches.dart` (`Switches` extends `BaseSwitches`, `SwitchStyle` values), `checkboxes.dart` (`Checkboxes`, `CheckboxStyle`), `radios.dart` (`Radios`, `RadioStyle`) and `segmented_controls.dart` (`SegmentedControls`, `SegmentedControlStyle`), each held by `Theme` when the app has it, like the buttons. `theme_file_classes`, `theme_class_shape`, `theme_static_access` and `theme_value_type` accept them, and `theme_parts_complete` does not ask for them.
* The file of a part whose name has two words is written in snake case, such as `segmented_controls.dart`.

## 2.4.0

* Follows fiber_log 2.0.0, where the logger `Log` becomes `Logan` and the annotation of a group `@LogMessages` becomes `@Log`: `typed_log_messages_only` reports `Logan.info` and the other severities of `Logan`, `log_messages_in_provider`, `log_messages_at_top` and `use_format` read the groups annotated with `@Log`, and the quick fix of `typed_log_messages_only` writes a new group with `@Log`.
* Keeps reading a project still on fiber_log 1: `Log.info` stays reported, a group annotated with `@LogMessages` stays a group, and the quick fix writes `@LogMessages` when the file sees it and not `@Log`.

## 2.3.0

* Reads typed variables in the texts of the strings CSV, written `{<type>_<name>}`: `s` for `String`, `i` for `int`, `d` for `double`, `ls` for `List<String>`, `li` for `List<int>` and `ld` for `List<double>`. A string with one variable becomes a method with one positional parameter (`add;title;{i_tasks} New task;{i_tasks} Nouvelle tâche` gives `String title(int tasks)`); two or more give named and required parameters, in the order they first appear in the fallback text. A list shows its values separated by a comma and a space (`5, 4, 3 tasks`). Any other brace, such as `{name}`, stays plain text.
* Refuses, with the line, the string, the language and the variable, a prefix that names no type (`{b_isOn}`), a name that cannot name a parameter (`{s_class}`), one name with two types, and languages of one string that do not write the same variables (`InvalidVariable`, `MismatchedVariables`).
* Counts the call `S.tasks.title(3)` as a use of `tasks.title`, not of the whole group `tasks`, so `unused`, `clean`, `common`, `repeated_string` and its quick fix read it like a getter.

## 2.2.0

* Reads `buttons.dart` as a part of the theme, as `fiber_app` 3.0.0 adds it: `Buttons` extends `BaseButtons` and gives `ButtonStyle` and `IconButtonStyle` values, and `Theme` holds it as `buttons` when the app has it, like the surfaces. `theme_file_classes`, `theme_class_shape`, `theme_static_access` and `theme_value_type` accept it, and `theme_parts_complete` does not ask for it.

## 2.1.0

* Reports a log written as a free text in `lib/`, through `Log.info` and the other severities of `Log` or through a `LogWriter` (`typed_log_messages_only`): an app writes only the typed messages of the `@LogMessages` group of a provider. Inside a provider, the quick fix declares the message in the group of the file, creating the group and its `part` when there is none, turns each value of the text into a named parameter, and calls it through the `log` of the provider.
* Requires `fiber_lint` 1.2.2.

## 2.0.0

* Follows `fiber_app` 2.0.0, whose types drop the `Fiber` prefix. The theme rules read the parts of a theme by their new bases, from `BaseTheme`, `BaseColors`, `BaseFonts` and `BaseSpacing` to `BaseSurfaces` and `BaseSprings`, and the values they give, such as `SpringMotion` and `SurfaceStyle`. `no_hardcoded_theme_value` reads the size of a `RawIcon`, and `no_platform_value_in_theme` reads `DevicePlatform`. An app still on `fiber_app` 1.x keeps `fiber_app_lints` 1.2.0.
* The strings written by `dart run fiber_app:strings` give a `StringsDelegate` that extends `BaseStringsDelegate`.

## 1.2.0

* Reads the parts a theme holds only when the app has them, as `fiber_app` 1.1.0 adds them: `springs.dart`, whose `Springs` extends `FiberSprings` and gives `FiberSpringMotion` values, and `surfaces.dart`, whose `Surfaces` extends `FiberSurfaces` and gives `FiberSurfaceStyle` values. `theme_file_classes`, `theme_class_shape` and `theme_value_type` accept them, and `theme_parts_complete` asks for neither.
* `stale_generated_widgets` follows the `Pressable` and `Bounceable` of `fiber_app` 1.1.0, built on the surfaces: the getter `pressable` styles `Pressable(...)`, `bounceable` styles `Bounceable(...)`, and every other getter gives both a constructor of its name. It no longer asks them to read the interaction, the opacities, the durations or the easings.

## 1.1.1

* Requires `fiber_lint` 1.0.2, `fiber_parity` 1.0.1, `analysis_server_plugin` 0.3.27, `analyzer` 14.8.0, `analyzer_plugin` 0.14.21, `dart_style` 3.1.14 and `meta` 1.19.0 or later, their latest versions.

## 1.1.0

* Reads the classes of `material_ui` and `cupertino_ui` as those of Flutter, such as `Colors`, `showDialog`, `ThemeData` and `InputDecoration`, so the rules that judge the colors, the dialogs, the texts, the platform and the literal families still report an app that takes Material from `material_ui`, as `fiber_app` does.

## 1.0.0

* Adds the analyzer plugin `fiber_app_lints`, which `package:fiber_app/lints.yaml` turns on, so an app never declares it.
* Adds the rules about provider, checked in any code that uses provider: `stale_provider_read`, `select_builder_mismatch`, `select_mutable_object`, `prefer_provider_select`, `untyped_provider_builder` and `unstored_subscription`, and the opt-in `unguarded_notify` and `unremoved_listener`.
* Adds the rules of the app side of a Fiber project, checked only in a package that depends on `fiber_app`: the imports (`fiber_imports_only`, `services_only_import`, and `theme_of_project_family`, which keeps an app to the theme library of the family its `pubspec.yaml` names), the texts and assets (`no_hardcoded_text`, `no_hardcoded_asset`, `repeated_string`), the routes (`use_typed_navigation`), the formatting (`use_format`, which leaves alone what a log writes, through `log.info` in a service or a message of a `@LogMessages` group), the layout of the app (`app_layout`, which keeps the texts in `lib/src/common/strings/strings.csv` and gives the `git mv` for a CSV still at `lib/src/common/strings.csv`), and the shape of the providers and the views.
* Reports a group of log messages declared outside the file of a provider (`log_messages_in_provider`), and one declared below the state or the provider, or a second group of a provider (`log_messages_at_top`), with a quick fix that moves the group above the state.
* Reports an extension the app shares declared outside `lib/src/common/extensions/` (`extension_in_common_extensions`), the extensions of the state of a provider and those without a public name left where they are.
* Reports on `lib/main.dart` an app whose theme misses one of `borders.dart`, `colors.dart`, `durations.dart`, `easings.dart`, `fonts.dart`, `interaction.dart`, `layout.dart`, `opacities.dart`, `radii.dart`, `shadows.dart`, `sizes.dart`, `spacing.dart`, `theme.dart` and `transitions.dart` in `lib/src/common/theme/` (`theme_files_in_common_theme`).
* Checks the theme in `lib/src/common/theme/`: what each file holds (`theme_file_classes`), the names (`theme_class_naming`), an `@override` only on the values Fiber requires, the quick fix removing the others (`theme_override_only_required`), the shape of the classes, with a `Theme` that holds its parts and nothing else (`theme_class_shape`), values written as `=>` getters of the type of their part, an `EdgeInsets` in the layout and a `ThemeChangeAnimation` in the transitions (`theme_value_getter`, `theme_value_type`), groups of colors and of sizes read through `Colors` and `Sizes` (`theme_color_groups_linked`), colors with a light and a dark value (`theme_color_light_dark`), styles that are the `style` of a `ThemeFont` (`theme_font_style`), no value that depends on the system or on a condition (`no_platform_value_in_theme`, `no_logic_in_theme`), scales named after their steps and written from the smallest (`theme_scale_name_not_value`, `theme_scale_order`), a `Theme` that holds its thirteen parts, the quick fix writing each missing one in its place (`theme_parts_complete`), and generated widgets that still match the theme, a `Separator` that draws in the borders, an `Icon` at the icon sizes, a `Pressable` in the interaction and the disabled opacity, and a `Bounceable` at the `fastest` duration and the `enter` easing included (`stale_generated_widgets`).
* Checks how the app reads its theme: through `Theme` (`theme_static_access`), and with no color, style, duration, radius, space, padding, change of mode, shadow, easing, width of border, opacity or size of icon written in a view or a widget, an easing matched by its curve, a padding equal to one of the layout read as `Theme.layout.<name>` (`no_hardcoded_theme_value`), each with a quick fix.
* Reports a member that overrides another one without `@override` (`annotate_overrides_outside_theme`), in place of the `annotate_overrides` of Dart, which `package:fiber_app/lints.yaml` turns off, but for the values of the theme Fiber gives a default for, written as plain getters; the quick fix adds the `@override`. `fiber theme unused` counts every value that overrides a getter of Fiber as read, with or without `@override`.
* Checks the rules shared with the services side, from `fiber_lint`, in a package that depends on `fiber_app`.
* Adds quick fixes, such as adding or completing a `select`, adding `.store(this)`, guarding a notify with an equality check, moving a repeated text to `common`, which the editor offers and `dart run fiber_app:fix` applies, and the `AddSelect` assist.
* Leaves the tests and the generated files out of the rules of the app side.
* Adds `package:fiber_app_lints/assets.dart` and `package:fiber_app_lints/strings.dart`, the reading of the assets and the strings that the commands of `fiber_app` share with the rules, `package:fiber_app_lints/theme.dart`, which finds the values of the theme no file reads for `fiber_app:theme_unused` and `fiber_app:theme_clean`, and `package:fiber_app_lints/code.dart`, which finds the views no file opens, the providers no view creates, the public members of a provider no view reads, the widgets no screen builds and the constants no other file reads for `fiber_app:code_unused` and `fiber_app:code_clean`. The strings, assets, values of the theme and code nothing uses are found by these commands, not by rules: a rule that reports on one file from what other files read would go stale in the editor. `unused_provider_member` reports only a private member of a provider, or one of its extension without a name, that the file of the provider never reads, and `unused_view_parameter` a parameter no code of its file reads: what they read is in the file itself.
* Adds `CommandExit`, exported by both libraries, the one set of exit codes of the commands of assets and of strings: `success` 0, `unusedFound` 1, `usage` 64, `dataError` and `nameConflict` 65, `noInput` 66, `cannotWrite` 73 and `invalidProject` 78.
* Adds `AssetOption`, the options of the commands of assets, which `AssetOptions.parse` reads and from which each command writes its usage line.
* Requires Dart 3.13 or later.
* Names every boolean with `is` in the affirmative, as `boolean_name_is` asks: `AssetOptions.isIncludingTests` and `isFailingOnUnused`, `AssetOption.isTakingValue`, `AssetKind.isOwnSectionUsed`, `StringChains.isReadingEveryGroup` and `UnusedThemeValues(isIncludingTests:)`. The fix of `disposed_after_await` writes `if (isDisposed) return;`.
