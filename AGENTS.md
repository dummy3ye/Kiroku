# Kiroku — Agent and contributor notes

Read this file and `ROADMAP.md` before changing the app.

## Product

Kiroku is a private, local-first interstitial journal for Android, Windows,
Linux, and macOS. It is a single-user app with no accounts, backend, runtime
network requests, telemetry, ads, paywalls, or feature gating. Journal data
stays in the platform's local SQLite database unless the user exports it.

The current app is Flutter/Dart. `legacy/` contains the archived Kotlin +
Jetpack Compose app; do not make new product changes there.

## Stack

- Flutter stable and Dart 3, using `material_ui` for Material widgets
- SQLite through `sqflite`, with `sqflite_common_ffi` on desktop
- Native Android alarm/notification receiver and local desktop notifications
- Android application ID `com.kiroku.app`, min SDK 26, target/compile SDK 36
- JDK 17 for Android builds

## Layout

```text
lib/
  main.dart                 database/settings startup
  app.dart                  theme host, tabs, and navigation
  data/db.dart              SQLite schema, migrations, and queries
  model/                    check-in, mood, and task models
  review/review.dart        pure, time-weighted mood-map calculations
  tasks/tasklogic.dart      pure task scheduling/completion rules
  tasks/notifications.dart  local notification platform bridge
  platform/                 desktop window lifecycle and platform details
  ui/theme.dart             themes and persisted display preferences
  ui/components/            timeline, icons, and shared widgets
  ui/screens/               Today, Tasks, Journal, Settings, and editors
android/                    Flutter host and native notification receivers
windows/, linux/, macos/    Flutter desktop runners
test/                       unit and widget tests
test/fixtures/              test-only sample entries; never runtime-seeded
legacy/                     archived Kotlin + Compose implementation
```

## Data and behavior

- Keep all database reads/writes in `lib/data/db.dart`.
- Schema changes require a versioned `onUpgrade` migration; never discard user
  data.
- Keep mood-map and task rules pure and unit-testable outside widgets.
- Mood-map segments last until the next rated check-in, or until now for today;
  percentages are time-weighted.
- Infinitum changes only the Today timeline data scope and day ordering.
- Keep the app local-first and all features free and unlocked.

## Design

- Calm, editorial layouts with whitespace; use app theme tokens, not hard-coded
  screen colors.
- Mood colors are defined in `lib/model/mood.dart`.
- Support all curated light and dark themes.
- Icons are custom-painted/vector assets, not emoji or glyphs.
- Keep check-in entry to two taps plus typing and avoid unrelated UI changes.

## Layouts

- Choose layout from the window width, not the operating system. The shared
  breakpoints are compact below 600px, medium from 600px to 839px, and expanded
  at 840px and above (`lib/ui/breakpoints.dart`).
- `RootShell` owns bottom navigation, the medium rail, the expanded sidebar,
  and per-destination content constraints. Keep all destinations mounted so
  switching tabs preserves their state and scroll position.
- Keep compact layouts unchanged. Medium screens use a centered 640px column;
  expanded screens use per-screen constraints, with Today's summary panel shown
  from 1200px. Settings expands to a 1440px maximum and uses two columns when
  the available content width reaches 1000px.
- Keep OS-specific window behavior under `lib/platform/`. Desktop bounds are
  stored in the existing local settings database; screens must not make
  platform-specific layout decisions.

## Commands

```bash
flutter pub get
flutter analyze
flutter test --concurrency=1
flutter build apk --debug
flutter build windows --debug
flutter build linux --debug
flutter build macos --debug
```

For release validation, CI also runs `flutter build apk --release` on version
tags. Run `pre-commit install` after installing pre-commit to enable the
repository hooks.

## Contribution rules

- Keep changes focused and follow existing patterns.
- Do not add dependencies unless the feature needs one.
- Do not add network calls, telemetry, or third-party SDKs that phone home.
- Do not modify `legacy/` for current app features.
- Run analyze, tests, and relevant platform builds for changes that affect the
  app. CI builds Windows, Linux, and macOS on their native runners.
- Update `ROADMAP.md` when completing a roadmap item.
