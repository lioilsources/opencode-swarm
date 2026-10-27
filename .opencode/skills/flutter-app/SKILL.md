---
name: flutter-app
description: Flutter and pure-Dart conventions — Riverpod state, Freezed/json_serializable models, pure game/business logic in lib/core without Flutter imports, widget and unit tests, dart:ffi bindings. Use when writing or changing Dart or Flutter code.
---
# Flutter / Dart conventions

## Structure
- `lib/core/` — pure Dart (rules, engines, models). **No `package:flutter` imports** here, so it runs under `dart test` and CLIs.
- `lib/features/<feature>/` — widgets + providers; `lib/main.dart` only bootstraps.
- Packages with only pure Dart (e.g. `*_core/`) use `dart test`; Flutter packages use `flutter test`.

## State & models
- Riverpod (`flutter_riverpod`, codegen `riverpod_annotation` if the repo uses it). Providers are top-level `final`; no singletons.
- Immutable models with Freezed (`@freezed`) + `json_serializable`. After editing annotated classes run `dart run build_runner build -d`.
- Prefer `sealed class` + pattern matching for state machines (Dart 3).

## Widgets
- `const` constructors wherever possible; split widgets > ~120 lines.
- Every interactive widget gets a `Key` used by tests (`Key('rating-star-3')`).
- Theme from `Theme.of(context)`; no hard-coded colors outside the theme.

## FFI
- Bindings live in `lib/src/ffi/`; open libraries with `DynamicLibrary.open` using a platform switch; typedef pairs `Native…`/`Dart…`; free native memory with `calloc.free` (package:ffi) in `try/finally`.

## Tests
- Unit: `test('…', () { … })` with `package:test` (pure Dart) or `flutter_test`.
- Widget: `await tester.pumpWidget(MaterialApp(home: …)); await tester.tap(find.byKey(…)); await tester.pump();`.
- Slow/self-play tests are tagged `@Tags(['slow'])` and excluded by default.
- Commands: `dart analyze`, `dart test` / `flutter test test/x_test.dart`, `dart format --set-exit-if-changed <files>`.
