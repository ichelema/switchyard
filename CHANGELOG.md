## [Unreleased]

## [7.2.2] - 2026-12-27

### Removed
- `Null`, `Maybe()` and the `null?` and `some?` methods on every object, deprecated since 6.0.0 (ICH-849). Use `Switchyard::Option`: `Option.some?(value)` instead of `Maybe(value)`, `none?` instead of `null?`, and `value_or` to read the value with a default. `Option` isn't a drop-in replacement: the section "Move from Maybe and Null to Option" of `docs/functional-programming.md` lists the differences.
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
-  Generazione YARD senza warning: le varianti create a runtime (`Result::Success`/`Failure`, `Option::None`) sono dichiarate via `@!parse` e compaiono nella documentazione con pagine proprie; corretti i link tra namespace ( 2026-08-03 ) [ sphynx79]

### Changed
-  Tutti i commenti del sorgente sono ora in inglese, coerenti con la documentazione YARD; rimossi i commenti ridondanti e i riferimenti a documenti di audit non inclusi nel repo ( 2026-08-03 ) [ sphynx79]

## [7.1.0] - 2026-07-30

### Added
-  Documentazione YARD completa su tutta la libreria: 32 file, 100% di copertura, 178 metodi documentati con esempi, parametri e valori restituiti ( 2026-07-30 ) [ sphynx79]
-  Generazione del sito documentale via `bundle exec rake yard` e preview con `bundle exec rake yard` ( 2026-07-30 ) [ sphynx79]
-  Dipendenza WEBrick per il server YARD su Ruby 4.0 ( 2026-07-30 ) [ sphynx79]

### Removed
-  Audit scripts (`audit/bench.rb`, `audit/verify_findings.rb`) — i finding sono già corretti e i benchmark obsoleti ( 2026-07-30 ) [ sphynx79]

## [7.0.0] - 2026-07-30

La gem viene rinominata da `functional-light-service` a `switchyard`; anche il
repository GitHub passa da `sphynx79/functional-light-service` a
`sphynx79/switchyard`. Nessun cambiamento funzionale rispetto alla 6.2.0.

### Migrazione alla 7.0

- Nel `Gemfile`, sostituisci `functional-light-service` con `switchyard` ed esegui `bundle install`.
- Aggiorna i percorsi di caricamento: `require "switchyard"` e, nei test, `require "switchyard/testing"`.
- Sostituisci il namespace `FunctionalLightService` con `Switchyard`.

### Changed
-  Rinominata la gem in `switchyard` (nome del pacchetto RubyGems, gemspec, require path, URL homepage) ( 2026-07-30 ) [ sphynx79]
-  Rinominato il repository GitHub in `sphynx79/switchyard` ( 2026-07-30 ) [ sphynx79]


## [6.2.0] - 2026-07-18

Port selettivo delle feature di light-service upstream 0.14-0.21 (niente Rails
support; solo aggiunte retro-compatibili).

### Added
-  skip_all_remaining!: salta tutto il resto dell'organizer, scope annidati compresi; non viene resettato da reduce_if/iterate/ecc. (upstream 0.21) ( 2026-07-18 ) [ sphynx79]
-  reduce_while: macro dell'organizer che controlla la condizione prima di ogni step (upstream 0.21) ( 2026-07-18 ) [ sphynx79]
-  reduce_if_else: come reduce_if ma con ramo else (upstream 0.17) ( 2026-07-18 ) [ sphynx79]
-  reduce_case: dispatch sugli step in base a un valore del context, kwargs :value/:when/:else (upstream 0.18) ( 2026-07-18 ) [ sphynx79]
-  expects :key, default: valore-o-lambda per chiavi attese opzionali; kwarg diverso da :default solleva UnusableExpectKeyDefaultError (upstream 0.17) ( 2026-07-18 ) [ sphynx79]
-  execute accetta un blocco oltre alla lambda (upstream master) ( 2026-07-18 ) [ sphynx79]
-  :organized_by tra le chiavi riservate del KeyVerifier: errore piu chiaro in caso di collisione (upstream 0.14) ( 2026-07-18 ) [ sphynx79]

### Changed
-  add_to_context registra anche gli accessor delle chiavi aggiunte (ctx.mia_chiave); chiavi che collidono con metodi del Context ora sollevano ReservedKeysInContextError invece di passare in silenzio (upstream 0.16) ( 2026-07-18 ) [ sphynx79]
-  i18n non e' piu una dipendenza runtime: di default i simboli si risolvono col nuovo adapter built-in (LocalizationMap + Configuration.locale); l'adapter I18n trasloca in FunctionalLightService::I18n::LocalizationAdapter e viene selezionato solo se l'applicazione carica la gem i18n (upstream 0.19/0.20) ( 2026-07-18 ) [ sphynx79]


## [6.1.0] - 2026-07-03

### Added
-  Sequencer: do-notation per Result con in_sequence/get/let/and_then/observe/and_yield, portato dalla gem deterministic (MIT) e incluso nel Prelude ( 2026-07-03 ) [ sphynx79]



## [6.0.0] - 2026-07-03

### Migrazione alla 6.0

Richiede **Ruby >= 3.1** (testato fino a Ruby 4.0).

- Usa `fetch(:chiave, nil)` se vuoi `nil` per una chiave assente. Senza un valore predefinito, `fetch` genera `KeyError`.
- Leggi e scrivi gli alias come nomi alternativi. `to_h` contiene solo le chiavi originali.
- Rinomina le chiavi di `expects` e `promises` che coincidono con metodi di `Hash` o `Context`. Non usare `:_aliases`, `:_before_actions` e `:_after_actions`.
- Usa `None` al posto di `Some(nil)` e cambia l'esito con `succeed!` o `fail!`, non con `outcome=`.
- Crea un contesto per ogni chiamata. Non condividere un contesto attivo tra thread.
- Nei blocchi annidati, `skip_remaining!` salta solo i passi restanti nel blocco corrente. Dentro `iterate` il ciclo prosegue con il prossimo elemento.
- Sostituisci `Maybe` e `Null` con `Option`, `Result#>=` con `try` e `Result#<<` con `pipe`. Combina i valori in modo esplicito al posto di `Result#+` e `Option#+`. Per silenziare gli avvisi usa `Switchyard::Deprecations.silenced = true`.

### Fixed
-  Gli hook before_actions/after_actions dichiarativi non vengono piu consumati dalla prima chiamata dell'organizer (bug critico + race condition in multi-thread) ( 2026-07-03 ) [ sphynx79]
-  La classe Action non trattiene piu l'ultimo context in una variabile di classe (race + memory retention) ( 2026-07-03 ) [ sphynx79]
-  Context#fetch rispetta il contratto di Hash#fetch: KeyError su chiave mancante, nessuna scrittura durante la lettura (BREAKING) ( 2026-07-03 ) [ sphynx79]
-  Alias simmetrici: lettura e scrittura risolvono entrambe verso la chiave originale; niente piu copie fisiche divergenti (BREAKING) ( 2026-07-03 ) [ sphynx79]
-  Rollback completo anche con la stessa action presente piu volte nella pipeline ( 2026-07-03 ) [ sphynx79]
-  fail! non muta piu l'hash di opzioni del chiamante ( 2026-07-03 ) [ sphynx79]
-  reset_skip_remaining! preserva l'outcome e il suo messaggio ( 2026-07-03 ) [ sphynx79]
-  Errore esplicito (ReservedKeysInContextError) quando una chiave expects/promises collide con un metodo esistente del Context (BREAKING) ( 2026-07-03 ) [ sphynx79]
-  Null: respond_to_missing? con la firma corretta; Some(nil) vietato (BREAKING); Context#outcome in sola lettura (BREAKING) ( 2026-07-03 ) [ sphynx79]
-  Spec compatibili con Ruby 3.1-3.4+ (formato Hash#inspect, messaggi NoMethodError, kwargs rspec-mocks) ( 2026-07-03 ) [ sphynx79]

### Added
-  Supporto al pattern matching nativo di Ruby (case/in) per Result/Option e tutti gli enum (deconstruct/deconstruct_keys) ( 2026-07-03 ) [ sphynx79]
-  Modulo Deprecations: warning non fatali, una volta per processo, silenziabili ( 2026-07-03 ) [ sphynx79]
-  Deprecati (funzionanti con warning): Maybe()/Null, Result#>=, Result#<<, Result#+, Option#+ ( 2026-07-03 ) [ sphynx79]
-  Audit tecnico completo con script di verifica e benchmark riproducibili in audit/ ( 2026-07-03 ) [ sphynx79]

### Performance
-  Operazioni Option/Result con dispatch diretto: value_or da ~29k a ~7,1M i/s (~245x) ( 2026-07-03 ) [ sphynx79]
-  Motore match 3x piu veloce (Binding#receiver, exhaustiveness memoizzata, cache degli Struct dei guard) ( 2026-07-03 ) [ sphynx79]
-  Rimosso il deprecation shim VerifyCallMethodExists (~17us per ogni with, pagato anche per item in iterate) ( 2026-07-03 ) [ sphynx79]
-  Accessor del context via method_missing con whitelist (niente singleton class per istanza); iterate senza inflection per chiamata; handler around_each di default costante. Overhead end-to-end per call: da ~55us a ~21us ( 2026-07-03 ) [ sphynx79]
-  frozen_string_literal: true in tutta la lib ( 2026-07-03 ) [ sphynx79]

### Changed
-  required_ruby_version >= 3.1; dev dependencies modernizzate (rspec 3.13, rubocop 1.75+, simplecov 0.22, solargraph 0.60); CI matrix Ruby 3.1/3.2/3.3/3.4/4.0 ( 2026-07-03 ) [ sphynx79]
-  README: sezione "Upgrading to 6.0", contratto di threading documentato, fix esempio fail_with_rollback! (residuo LightService::) ( 2026-07-03 ) [ sphynx79]

### Removed
-  Kernel.eval in impl (sostituito da const_get); dead code (macro ctx di Action) ( 2026-07-03 ) [ sphynx79]


## [0.5.4] - 2026-07-03
### Fixed
-  Blocca rexml < 3.3 per compatibilita con simplecov-cobertura 2.1.0 (fix CI Codecov: Malformed XML No root element) ( 2026-07-03 ) [ sphynx79]


## [0.5.3] - 2026-07-03
### Changed
-  Aggiornato il badge Download Count da herokuapp (dismesso) a shields.io ( 2026-07-03 ) [ sphynx79]
-  Riformattato il README: normalizzazione markdown e line-ending ( 2026-07-03 ) [ sphynx79]


## [0.5.2] - 2022-01-30
### Fixed
-  Risoltro problema codecov upload perche non avevo settato il token ( 2025-05-16 ) [ sphynx79]


## [0.5.1] - 2022-01-30
### Removed
-  Rimuove supporto Travis CI, migrazione completa a GitHub Actions ( 2025-05-16 ) [ sphynx79]

## [0.5.0] - 2022-01-30
### GitHub
-  Aggiunto variabile RUN_COVERAGE_REPORT per eseguire il coverage solo nelle azioni di github  ( 2022-01-30 ) [ sphynx79]

### Github
-  Aggiornato il sistema per fare l'upload del coverage in https://docs.codecov.com/ nelle action di github  ( 2022-01-30 ) [ sphynx79]

### Test
-  organized_by with TestReduceIf organizer  ( 2022-01-30 ) [ sphynx79]
-  amend expectation titles to be clearer  ( 2022-01-30 ) [ sphynx79]
-  ensure that ctx.organized_by returns correct values  ( 2022-01-30 ) [ sphynx79]

### Style
-  sistemato per rubocop 2 allinemaenti parametri keyword  ( 2022-01-30 ) [ sphynx79]

### Doc
-  update README with notes about organized_by re: rollback  ( 2022-01-30 ) [ sphynx79]

### Added
-  ensure organized_by attr is set on context when Organizer is used  ( 2022-01-30 ) [ sphynx79]
-  add `Context#organized_by` attr  ( 2022-01-30 ) [ sphynx79]



## [0.4.9] - 2022-01-30
### Added
-  Agginyo altri test per #add_to_context e #add_aliases e inserito nel README l'utilizzo di add_to_context  ( 2022-01-30 ) [ sphynx79]

### Changed
-  migliorato spec per #add_aliases method  ( 2022-01-30 ) [ sphynx79]
-  migliorato la descrizione per spec add add_to_context method  ( 2022-01-30 ) [ sphynx79]



## [0.4.8] - 2022-01-30
### Added
-  Aggiuhnto il supporto per add_to_context and add_aliases organizer methods  ( 2022-01-30 ) [ sphynx79]



## [0.4.7] - 2022-01-29
### Fixed
-  sistemato il problema di rspec che mi dava un errore su un test ho dovuto fissare rspec-mocks alla versione 3.10.2 la 3.10.3 mi dava problemi  ( 2022-01-29 ) [ sphynx79]



## [0.4.6] - 2022-01-29
### Fixed
-  sistemato problema github action non trovava i gemfile rinominati  ( 2022-01-29 ) [ sphynx79]



## [0.4.5] - 2022-01-29
### Fixed
-  corretto il problema di spec che non passava i test option_spec match  ( 2022-01-29 ) [ sphynx79]
-   Aggiornato Appraisals per eseguire i test rspec e rubocop con diverse versione di i18n e dry_inflector  ( 2022-01-28 ) [ sphynx79]
-  Fix the spec description, order <=200 should not have free shipping  ( 2022-01-27 ) [ sphynx79]



## [0.4.4] - 2022-01-27
### Updated
-  Aggiornato la versione è sistemato problema upload codeconv  ( 2022-01-27 ) [ sphynx79]



## [0.4.3] - 2022-01-27
### Added
-  Aggiunto lo stato di codecov nel file readme  ( 2022-01-27 ) [ sphynx79]



## [0.4.2] - 2022-01-27
### Fixed
-  sistemato il path dove codeconv cerca il file del coverage  ( 2022-01-27 ) [ sphynx79]



## [0.4.1] - 2022-01-27
### Added
-  aggiunto supporto per codecov.com  ( 2022-01-27 ) [ sphynx79]



## [0.4.0] - 2022-01-27
### Aupdated
-  Aggioranto il readme, invece di travis uso il simbolo di github actions per vedere se tutti i test hanno dato esito positivo (rubocop,rspec)  ( 2022-01-27 ) [ sphynx79]



## [0.3.9] - 2022-01-26


## [0.3.8] - 2022-01-26
### Added
-  Aggiunto actions per fare i test in github  ( 2022-01-26 ) [ sphynx79]



## [0.3.7] - 2022-01-26


## [0.3.6] - 2022-01-26


## [0.3.5] - 2022-01-26


## [0.3.4] - 2021-12-15


## [0.3.3] - 2021-12-15
### Fixed
-  Corretto il problema di passare un hash per avere il dettaglio dell'errore quando fallisce  ( 2021-12-15 ) [ sphynx]



## [0.3.2] - 2020-07-17
### Changed
-  Ottimizzato performance di Deterministic [enum,result]  ( 2020-07-17 ) [ sphynx79]



## [0.3.1] - 2020-02-16


## [0.3.0] - 2020-02-16
### Removed
-  Rimosso completamente activesupport  ( 2020-02-16 ) [ sphynx79]



## [0.2.9.2] - 2020-02-16
### Removed
-  Rimosso ActiveSupport::Deprecation per i warning di deprecation  ( 2020-02-16 ) [ sphynx79]



## [0.2.9.1] - 2020-02-16
### Fixed
-  Sto cercando di sistemate il problema di travis che da errore per activesupport  ( 2020-02-16 ) [ sphynx79]



## [0.2.9] - 2020-02-16
### Fixed
-  Travis va in errore aggiunt activesupport al mio gemfile  ( 2020-02-16 ) [ sphynx79]



## [0.2.8] - 2020-02-16
### Removed
-  rimosso supporto a activesupport 5  ( 2020-02-16 ) [ sphynx79]



## [0.2.7] - 2020-02-16
### Fix
-  Risolto problema travis bundle update  ( 2020-02-16 ) [ sphynx79]



## [0.2.6] - 2020-02-16
### Fixed
-  FiFix problem /dev/null windows, e corretto il bug sul metodo failure?  ( 2020-02-16 ) [ sphynx79]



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
-  cambiato versione parto dalla 0.1.0  ( 2019-02-17 ) [ sphynx79]



## [0.2.0] - 2019-02-17
### Removed
-  remove all orchestrator reference  ( 2019-02-17 ) [ sphynx79]

## [0.1.0] - 2019-02-17
### Changed
-  fork light-service gem and create first commmit  ( 2019-02-17 ) [ sphynx79]
