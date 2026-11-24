# Tendra — Adaptive Study Planner

*Grow at your own pace.*

Android-first Flutter + Firebase app (Academic MVP). Governing documents: `docs/governance/` (GOV-001, DEC-001, PRD-001). Figma references: `design/figma/`.

## First-time setup (once)

Run inside this folder:

```
flutter create --org com.kenneth --project-name tendra --platforms android .
flutter pub get
```

`flutter create .` only adds the missing Android files; it does not overwrite `lib/`, `test/` or `pubspec.yaml`.

## Run and check

```
flutter analyze
flutter test
flutter run
```

## Architecture: MVVM (Flutter's recommended app architecture)

```
lib/
  main.dart              entry point (ProviderScope; Firebase init from Day 2)
  app.dart               TendraApp: theme + router
  routing/               routes.dart (paths), router.dart (GoRouter + bottom-nav shell)
  ui/                    UI layer = Views + ViewModels
    core/themes/         colours, fonts, ThemeData
    core/ui/             shared widgets (buttons, cards, headers, empty states)
    shell/widgets/       bottom navigation, app shell, quick-create sheet
    <feature>/
      view_models/       <feature>_view_model.dart — Riverpod Notifier holding UI state
      widgets/           <feature>_screen.dart and its widgets — draw state, forward taps
  data/                  Model layer: services/ (Firebase wrappers), repositories/ (single source of truth)
  domain/                pure Dart: models/ and scheduling/ engine (no Flutter, no Firebase)
  utils/                 small helpers (clock, temporary "not ready" messages)
test/                    mirrors lib/ (ViewModel unit tests, scheduling tests, widget tests)
```

Rules:
- Views → ViewModels → Repositories → Services. Never skip a layer.
- One ViewModel per screen that has logic. Views contain no business logic.
- Scheduling rules live only in `domain/scheduling` and every rule has a unit test.

## Branching

See [docs/BRANCHING.md](docs/BRANCHING.md): `main` (releases) ← `develop` (integration) ← `feature/<dd>-<name>`.

## Fonts

DM Serif Display and Manrope, both SIL Open Font License (`assets/fonts/OFL-*.txt`).
