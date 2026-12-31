## [Unreleased]

### Changed
- The gem homepage is now [switchyard.it](https://switchyard.it). The gem page on RubyGems also links to the source code and the changelog.

## [7.2.4] - 2026-12-29

### Fixed
- `match` no longer ignores what it can't use as a condition (ICH-850). These fixes can change the result of existing code, so check your `match` blocks:
  - A value or a class passed to a variant, as in `Success(1) { ... }`, raises an `ArgumentError` that points to `where`. Before, the block matched every `Success`.
  - A `where` guard also works when the block has no parameters, as in `Success(where { s == 1 }) { ... }`. Before, the guard was ignored and the block always matched.
- A `match` block can use `_` for more than one value, as in `Rect() { |_, _| ... }`. Before, it raised `ArgumentError: duplicate member: _`.
- `expects` raises `UnusableExpectKeyDefaultError` when the class is defined if `default` comes with several keys or with no key, or if any option isn't `default` (ICH-851). Before, `expects :a, :b, default: 1` defined an action that failed at every execution, and `expects :a, default: 1, foo: 2` ignored `foo`.

## [7.2.3] - 2026-12-28

### Changed
- An organizer no longer prepares the log when neither the organizer nor the application has set a logger. A workflow of three small actions takes about 15% less time.
- The gem package contains only the library, the guides, the README, the changelog and the license: 65 KB instead of 1.6 MB. The tests and the examples are in the repository.
- The guides in `docs/` are now eight, numbered in reading order. The organizer constructs and the action hooks have a guide of their own. The files have new names, so update your links to them.

### Fixed
- With `Switchyard::Configuration.logger = nil`, a missing or a reserved key raises its own error, such as `ExpectedKeysNotInContextError`. Before, it raised `NoMethodError`.

## [7.2.2] - 2026-12-27

### Removed
- `Null`, `Maybe()` and the `null?` and `some?` methods on every object, deprecated since 6.0.0 (ICH-849). Use `Switchyard::Option`: `Option.some?(value)` instead of `Maybe(value)`, `none?` instead of `null?`, and `value_or` to read the value with a default. `Option` isn't a drop-in replacement: the section [Move from Maybe and Null to Option](https://github.com/ichelema/switchyard/blob/v7.2.2/docs/functional-programming.md#move-from-maybe-and-null-to-option) of the 7.2.2 guide lists the differences.
- The files `switchyard/functional/maybe` and `switchyard/functional/null`. Remove their `require` from your code.
- `require "switchyard"` no longer defines a global `Null` class, so your application can define its own.

## [7.2.1] - 2026-12-26

### Changed
- Switchyard no longer depends on `dry-inflector`: it includes the inflection rules it needs, copied from dry-inflector 1.3.1. `logger`, which ships with Ruby, is the only runtime dependency.
- The installation with the HighSecurity trust policy no longer needs to install unsigned gems first.
- With dry-inflector 1.2.0 or older, which is the newest version for Ruby 3.1, a few results were different: `iterate(:taxes, ...)` set `:taxis` and now sets `:tax`, and the message key of a class such as `XMLId` was `xml_id` and is now `xmlid`.

### Removed
- The constants `Switchyard::LocalizationAdapter::INFLECTOR` and `Switchyard::Organizer::Iterate::INFLECTOR`.
- `Dry::Inflector` is no longer loaded by Switchyard. If your code uses it, for example in a custom localization adapter, add `dry-inflector` to your Gemfile.

## [7.2.0] - 2026-12-26

### Added
- Signed releases on RubyGems and installation with the HighSecurity trust policy: see Setup in the README.
- Ten runnable examples in `examples/`, each checked against the output it documents by `spec/examples_spec.rb`.
- API documentation site at [ichelema.github.io/switchyard](https://ichelema.github.io/switchyard/), published on every release tag.

### Changed
- Replaced the login example with a runnable quick start and moved the detailed documentation into six guides in `docs/`.
- Updated the gem homepage to point to `ichelema/switchyard`.

### Fixed
- Removed the duplicate `frozen_string_literal` comment that made `ruby -w` print a warning when the gem loads.
- Corrected the API documentation of `with_callback`: it takes an action, not a lambda.

## [7.1.2] - 2026-08-09

### Added
-  RuboCop plugins `rubocop-performance` and `rubocop-thread_safety`, with targeted excludes for the intentional class-level state; new development dependency `rubocop-thread_safety` (ICH-63) ( 2026-08-09 ) [ sphynx79]
-  Project mise configuration with Ruby 3.4 and check tasks (`mise run check`, `spec`, `rubocop`) ( 2026-08-09 ) [ sphynx79]

### Changed
-  README: added the project logo and replaced the flow screenshots with animated GIFs; removed the images no longer referenced ( 2026-08-09 ) [ sphynx79]

## [7.1.1] - 2026-08-03

### Fixed
-  YARD generates the documentation without warnings: the variants created at runtime (`Result::Success`/`Failure`, `Option::None`) are declared with `@!parse` and have their own pages in the documentation; fixed the links between namespaces ( 2026-08-03 ) [ sphynx79]

### Changed
-  All the comments in the source are now in English, like the YARD documentation; removed the redundant comments and the references to audit documents that are not in the repository ( 2026-08-03 ) [ sphynx79]

## [7.1.0] - 2026-07-30

### Added
-  Complete YARD documentation for the whole library: 32 files, 100% coverage, 178 methods documented with examples, parameters and return values ( 2026-07-30 ) [ sphynx79]
-  Documentation site generated with `bundle exec rake yard` and previewed with `bundle exec rake yard` ( 2026-07-30 ) [ sphynx79]
-  WEBrick dependency for the YARD server on Ruby 4.0 ( 2026-07-30 ) [ sphynx79]

### Removed
-  Audit scripts (`audit/bench.rb`, `audit/verify_findings.rb`) — the findings are already fixed and the benchmarks are obsolete ( 2026-07-30 ) [ sphynx79]

## [7.0.0] - 2026-07-30

The gem is renamed from `functional-light-service` to `switchyard`, and the
GitHub repository moves from `sphynx79/functional-light-service` to
`sphynx79/switchyard`. No functional changes since 6.2.0.

### Migrating to 7.0

- In the `Gemfile`, replace `functional-light-service` with `switchyard` and run `bundle install`.
- Update the load paths: `require "switchyard"` and, in the tests, `require "switchyard/testing"`.
- Replace the namespace `FunctionalLightService` with `Switchyard`.

### Changed
-  Renamed the gem to `switchyard` (RubyGems package name, gemspec, require path, homepage URL) ( 2026-07-30 ) [ sphynx79]
-  Renamed the GitHub repository to `sphynx79/switchyard` ( 2026-07-30 ) [ sphynx79]


## [6.2.0] - 2026-07-18

Selective port of the features of upstream light-service 0.14-0.21 (no Rails
support; only backward-compatible additions).

### Added
-  skip_all_remaining!: skips the whole rest of the organizer, including nested scopes; reduce_if/iterate/etc. do not reset it (upstream 0.21) ( 2026-07-18 ) [ sphynx79]
-  reduce_while: organizer macro that checks the condition before each step (upstream 0.21) ( 2026-07-18 ) [ sphynx79]
-  reduce_if_else: like reduce_if, with an else branch (upstream 0.17) ( 2026-07-18 ) [ sphynx79]
-  reduce_case: chooses the steps from a value of the context, kwargs :value/:when/:else (upstream 0.18) ( 2026-07-18 ) [ sphynx79]
-  expects :key, default: value-or-lambda for optional expected keys; a kwarg other than :default raises UnusableExpectKeyDefaultError (upstream 0.17) ( 2026-07-18 ) [ sphynx79]
-  execute accepts a block as well as a lambda (upstream master) ( 2026-07-18 ) [ sphynx79]
-  :organized_by is now one of the reserved keys of KeyVerifier: clearer error in case of a collision (upstream 0.14) ( 2026-07-18 ) [ sphynx79]

### Changed
-  add_to_context also registers the accessors of the added keys (ctx.my_key); keys that collide with methods of Context now raise ReservedKeysInContextError instead of passing silently (upstream 0.16) ( 2026-07-18 ) [ sphynx79]
-  i18n is no longer a runtime dependency: by default symbols are resolved by the new built-in adapter (LocalizationMap + Configuration.locale); the I18n adapter moves to FunctionalLightService::I18n::LocalizationAdapter and is selected only if the application loads the i18n gem (upstream 0.19/0.20) ( 2026-07-18 ) [ sphynx79]


## [6.1.0] - 2026-07-03

### Added
-  Sequencer: do-notation for Result with in_sequence/get/let/and_then/observe/and_yield, ported from the deterministic gem (MIT) and included in the Prelude ( 2026-07-03 ) [ sphynx79]



## [6.0.0] - 2026-07-03

### Migrating to 6.0

Requires **Ruby >= 3.1** (tested up to Ruby 4.0).

- Use `fetch(:key, nil)` if you want `nil` for a missing key. Without a default value, `fetch` raises `KeyError`.
- Read and write aliases as alternative names. `to_h` contains only the original keys.
- Rename the keys of `expects` and `promises` that match methods of `Hash` or `Context`. Do not use `:_aliases`, `:_before_actions` and `:_after_actions`.
- Use `None` instead of `Some(nil)`, and change the outcome with `succeed!` or `fail!`, not with `outcome=`.
- Create a context for each call. Do not share a live context between threads.
- In nested blocks, `skip_remaining!` skips only the remaining steps of the current block. Inside `iterate`, the loop goes on with the next element.
- Replace `Maybe` and `Null` with `Option`, `Result#>=` with `try` and `Result#<<` with `pipe`. Combine the values explicitly instead of using `Result#+` and `Option#+`. To silence the warnings, use `Switchyard::Deprecations.silenced = true`.

### Fixed
-  The declarative before_actions/after_actions hooks are no longer consumed by the first call of the organizer (critical bug + race condition with multiple threads) ( 2026-07-03 ) [ sphynx79]
-  The Action class no longer keeps the last context in a class variable (race + memory retention) ( 2026-07-03 ) [ sphynx79]
-  Context#fetch follows the contract of Hash#fetch: KeyError for a missing key, no writes while reading (BREAKING) ( 2026-07-03 ) [ sphynx79]
-  Symmetric aliases: reads and writes both resolve to the original key; no more physical copies that diverge (BREAKING) ( 2026-07-03 ) [ sphynx79]
-  Complete rollback even when the same action appears more than once in the pipeline ( 2026-07-03 ) [ sphynx79]
-  fail! no longer mutates the options hash of the caller ( 2026-07-03 ) [ sphynx79]
-  reset_skip_remaining! preserves the outcome and its message ( 2026-07-03 ) [ sphynx79]
-  Explicit error (ReservedKeysInContextError) when an expects/promises key collides with an existing method of Context (BREAKING) ( 2026-07-03 ) [ sphynx79]
-  Null: respond_to_missing? with the correct signature; Some(nil) is forbidden (BREAKING); Context#outcome is read-only (BREAKING) ( 2026-07-03 ) [ sphynx79]
-  Specs compatible with Ruby 3.1-3.4+ (Hash#inspect format, NoMethodError messages, rspec-mocks kwargs) ( 2026-07-03 ) [ sphynx79]

### Added
-  Support for the native pattern matching of Ruby (case/in) for Result/Option and all enums (deconstruct/deconstruct_keys) ( 2026-07-03 ) [ sphynx79]
-  Deprecations module: non-fatal warnings, once per process, that can be silenced ( 2026-07-03 ) [ sphynx79]
-  Deprecated (still working, with a warning): Maybe()/Null, Result#>=, Result#<<, Result#+, Option#+ ( 2026-07-03 ) [ sphynx79]
-  Complete technical audit with verification scripts and reproducible benchmarks in audit/ ( 2026-07-03 ) [ sphynx79]

### Performance
-  Option/Result operations with direct dispatch: value_or from ~29k to ~7.1M i/s (~245x) ( 2026-07-03 ) [ sphynx79]
-  match engine 3x faster (Binding#receiver, memoized exhaustiveness, cache of the guard Structs) ( 2026-07-03 ) [ sphynx79]
-  Removed the VerifyCallMethodExists deprecation shim (~17us for each with, also paid for each item in iterate) ( 2026-07-03 ) [ sphynx79]
-  Context accessors through method_missing with a whitelist (no singleton class per instance); iterate without inflection on each call; constant default around_each handler. End-to-end overhead per call: from ~55us to ~21us ( 2026-07-03 ) [ sphynx79]
-  frozen_string_literal: true in the whole lib ( 2026-07-03 ) [ sphynx79]

### Changed
-  required_ruby_version >= 3.1; updated dev dependencies (rspec 3.13, rubocop 1.75+, simplecov 0.22, solargraph 0.60); CI matrix Ruby 3.1/3.2/3.3/3.4/4.0 ( 2026-07-03 ) [ sphynx79]
-  README: "Upgrading to 6.0" section, documented threading contract, fixed the fail_with_rollback! example (leftover LightService::) ( 2026-07-03 ) [ sphynx79]

### Removed
-  Kernel.eval in impl (replaced by const_get); dead code (ctx macro of Action) ( 2026-07-03 ) [ sphynx79]


## [0.5.4] - 2026-07-03
### Fixed
-  Lock rexml < 3.3 for compatibility with simplecov-cobertura 2.1.0 (fixes the Codecov CI: Malformed XML No root element) ( 2026-07-03 ) [ sphynx79]


## [0.5.3] - 2026-07-03
### Changed
-  Moved the Download Count badge from herokuapp (discontinued) to shields.io ( 2026-07-03 ) [ sphynx79]
-  Reformatted the README: normalized markdown and line endings ( 2026-07-03 ) [ sphynx79]


## [0.5.2] - 2022-01-30
### Fixed
-  Fixed the codecov upload, which failed because the token was not set ( 2025-05-16 ) [ sphynx79]


## [0.5.1] - 2022-01-30
### Removed
-  Remove Travis CI support, complete migration to GitHub Actions ( 2025-05-16 ) [ sphynx79]

## [0.5.0] - 2022-01-30
### GitHub
-  Added the RUN_COVERAGE_REPORT variable to run the coverage only in GitHub Actions  ( 2022-01-30 ) [ sphynx79]

### Github
-  Updated the upload of the coverage to https://docs.codecov.com/ in GitHub Actions  ( 2022-01-30 ) [ sphynx79]

### Test
-  organized_by with TestReduceIf organizer  ( 2022-01-30 ) [ sphynx79]
-  amend expectation titles to be clearer  ( 2022-01-30 ) [ sphynx79]
-  ensure that ctx.organized_by returns correct values  ( 2022-01-30 ) [ sphynx79]

### Style
-  fixed 2 alignments of keyword parameters for rubocop  ( 2022-01-30 ) [ sphynx79]

### Doc
-  update README with notes about organized_by re: rollback  ( 2022-01-30 ) [ sphynx79]

### Added
-  ensure organized_by attr is set on context when Organizer is used  ( 2022-01-30 ) [ sphynx79]
-  add `Context#organized_by` attr  ( 2022-01-30 ) [ sphynx79]



## [0.4.9] - 2022-01-30
### Added
-  Added more tests for #add_to_context and #add_aliases, and the use of add_to_context to the README  ( 2022-01-30 ) [ sphynx79]

### Changed
-  improved the spec for the #add_aliases method  ( 2022-01-30 ) [ sphynx79]
-  improved the description of the spec for the add_to_context method  ( 2022-01-30 ) [ sphynx79]



## [0.4.8] - 2022-01-30
### Added
-  Added support for the add_to_context and add_aliases organizer methods  ( 2022-01-30 ) [ sphynx79]



## [0.4.7] - 2022-01-29
### Fixed
-  fixed an rspec error in a test: rspec-mocks is locked to version 3.10.2, because 3.10.3 caused problems  ( 2022-01-29 ) [ sphynx79]



## [0.4.6] - 2022-01-29
### Fixed
-  fixed the GitHub Action that did not find the renamed gemfiles  ( 2022-01-29 ) [ sphynx79]



## [0.4.5] - 2022-01-29
### Fixed
-  fixed the option_spec match tests, which did not pass  ( 2022-01-29 ) [ sphynx79]
-   Updated Appraisals to run the rspec and rubocop tests with different versions of i18n and dry_inflector  ( 2022-01-28 ) [ sphynx79]
-  Fix the spec description, order <=200 should not have free shipping  ( 2022-01-27 ) [ sphynx79]



## [0.4.4] - 2022-01-27
### Updated
-  Updated the version and fixed the codecov upload  ( 2022-01-27 ) [ sphynx79]



## [0.4.3] - 2022-01-27
### Added
-  Added the codecov status to the readme file  ( 2022-01-27 ) [ sphynx79]



## [0.4.2] - 2022-01-27
### Fixed
-  fixed the path where codecov looks for the coverage file  ( 2022-01-27 ) [ sphynx79]



## [0.4.1] - 2022-01-27
### Added
-  added support for codecov.com  ( 2022-01-27 ) [ sphynx79]



## [0.4.0] - 2022-01-27
### Updated
-  Updated the readme: the GitHub Actions badge replaces the Travis one to show whether all the tests passed (rubocop,rspec)  ( 2022-01-27 ) [ sphynx79]



## [0.3.9] - 2022-01-26


## [0.3.8] - 2022-01-26
### Added
-  Added actions to run the tests on GitHub  ( 2022-01-26 ) [ sphynx79]



## [0.3.7] - 2022-01-26


## [0.3.6] - 2022-01-26


## [0.3.5] - 2022-01-26


## [0.3.4] - 2021-12-15


## [0.3.3] - 2021-12-15
### Fixed
-  Fixed the problem of passing a hash to get the details of the error on failure  ( 2021-12-15 ) [ sphynx]



## [0.3.2] - 2020-07-17
### Changed
-  Improved the performance of Deterministic [enum,result]  ( 2020-07-17 ) [ sphynx79]



## [0.3.1] - 2020-02-16


## [0.3.0] - 2020-02-16
### Removed
-  Removed activesupport completely  ( 2020-02-16 ) [ sphynx79]



## [0.2.9.2] - 2020-02-16
### Removed
-  Removed ActiveSupport::Deprecation for the deprecation warnings  ( 2020-02-16 ) [ sphynx79]



## [0.2.9.1] - 2020-02-16
### Fixed
-  Trying to fix the Travis error caused by activesupport  ( 2020-02-16 ) [ sphynx79]



## [0.2.9] - 2020-02-16
### Fixed
-  Travis fails: added activesupport to the gemfile  ( 2020-02-16 ) [ sphynx79]



## [0.2.8] - 2020-02-16
### Removed
-  removed support for activesupport 5  ( 2020-02-16 ) [ sphynx79]



## [0.2.7] - 2020-02-16
### Fix
-  Fixed the Travis bundle update problem  ( 2020-02-16 ) [ sphynx79]



## [0.2.6] - 2020-02-16
### Fixed
-  Fixed the /dev/null problem on Windows and the bug in the failure? method  ( 2020-02-16 ) [ sphynx79]



## [0.2.5] - 2019-02-24


## [0.2.4] - 2019-02-24


## [0.2.3] - 2019-02-24
### Added
-  test for null and option  ( 2019-02-24 ) [ sphynx79]



## [0.2.2] - 2019-02-24
### Added
-  make readme + some fix  ( 2019-02-24 ) [ sphynx79]



## [0.2.1] - 2019-02-17


## [0.2.1] - 2019-02-17
### Fixed
-  remove doble version in changelog  ( 2019-02-17 ) [ sphynx79]

### Removed
-  remove all orchestrator reference  ( 2019-02-17 ) [ sphynx79]

### Changed
-  changed the version, starting from 0.1.0  ( 2019-02-17 ) [ sphynx79]



## [0.2.0] - 2019-02-17
### Removed
-  remove all orchestrator reference  ( 2019-02-17 ) [ sphynx79]

## [0.1.0] - 2019-02-17
### Changed
-  fork light-service gem and create first commmit  ( 2019-02-17 ) [ sphynx79]
