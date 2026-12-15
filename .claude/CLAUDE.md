# fiber_app_lints

This file is the entry point of the internal notes of `d-fiber/fiber_app_lints`. It holds
what every session needs. The notes live in the repository, under `.claude/`, which
`.gitignore` does not exclude and `dart pub publish` leaves out of the archive.

The repository holds the Dart package `fiber_app_lints`, at its root: the analyzer plugin
of `fiber_app`, its rules and quick fixes, and the reading of the assets, the strings, the
theme and the code that the commands of `fiber_app` share with the rules. It comes from
`fiber/app_lints` of the Fiber monorepo, whose history it keeps. The package is pure
Dart, without Flutter and without build hooks, so the analysis server can compile it.
It is published on pub.dev; `fiber_app` depends on it and turns it on from its own
`lints.yaml`.

---

## The repository

```
pubspec.yaml          fiber_app_lints 1.0.0: analyzer, analysis_server_plugin, fiber_lint, fiber_parity
analysis_options.yaml the rules of the package itself, 120 columns
lib/main.dart         the plugin the analysis server loads (AppPlugin)
lib/fiber_app_lints.dart  the rules of the app side, for the fix command of fiber_app
lib/assets.dart, strings.dart, theme.dart, code.dart
                      the reading the commands of fiber_app share with the rules
lib/src/
  rules/              one folder per subject: provider, view, theme, strings, assets...
  fixes/              the quick fixes, in the same folders
  analysis/           what the rules and fixes share: reads, types, files of a feature
  assets/ strings/ theme/ code/  the libraries of the commands
test/
  src/                one test per rule, fix or reader, mirroring lib/src/
  support/            the bases of the rule tests, EditorFix, the stubs of fiber_app
  assets/fixtures/    the fonts (OFL subsets of Poppins) and Lottie files the readers read
  integration/        whole screens checked against every rule
example/README.md     what pub.dev shows as the example: no code, no dependency
.github/              the workflows and the scripts they run
```

The rule tests never depend on `fiber_app`: `test/support/` writes the stubs of the API
they need (`ProviderNotifier`, the theme classes, `Services`) into the in-memory package.
No file of this repository may point at `fiber_app` with `path:`; a cycle between the
two repositories breaks both.

### The license header

The package is proprietary, under the Fiber license of `LICENSE`, all rights reserved,
even though the repository is public. Every hand-written Dart file starts with the header
of the other files, copied as is, then a blank line. No comment in YAML or JSON files.

---

## The checks

Every command the CI runs passes locally before a push:

```
dart format --set-exit-if-changed .
dart analyze --fatal-infos .
dart test
dart test --coverage-path=coverage/lcov.info --coverage-package=fiber_app_lints
bash .github/scripts/check_coverage.sh coverage/lcov.info 95
dart pub downgrade && dart analyze --fatal-infos lib && dart pub upgrade
dart doc --validate-links --output /tmp/fiber_app_lints_doc
dart pub publish --dry-run
dart pub global run pana --no-warning --exit-code-threshold 10 .
```

The coverage never goes below 95 %: a new rule comes with tests of its diagnostics and of
its quick fix on sample sources. pana loses 10 points for the license, which pub.dev does
not recognise as open source; that is the only allowance.

---

## Branches, commits and releases

- One pull request per subject to `main`, merged by squash, once the CI is green. `main`
  is protected by a ruleset.
- Titles and commits follow Conventional Commits (`feat:`, `fix:`, `test:`, `chore:`...),
  in English, imperative, without a final period. No message mentions a tool or an AI,
  and none carries a `Co-Authored-By`.
- Every commit is authored by the noreply address of the maintainer: the repository is
  public.
- A release is a pull request that raises `version:` in `pubspec.yaml` and starts
  `CHANGELOG.md` with `## <version>`. Once merged, the CI tags `v<version>` and starts
  `publish.yml`, which publishes to pub.dev through the `pub.dev` environment. The first
  version is published by hand from a clean clone of `main`.

## The Dart rules

- No records; one positional parameter at most, named parameters from the second on.
- Everything typed; booleans named `is...`.
- Members in the order: fields, constructors, methods.
- No `fvm`.
