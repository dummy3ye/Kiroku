# Kiroku

[![Flutter CI](https://github.com/dummy3ye/Kiroku/actions/workflows/flutter-ci.yml/badge.svg?branch=master)](https://github.com/dummy3ye/Kiroku/actions/workflows/flutter-ci.yml)
[![Latest release](https://img.shields.io/github/v/release/dummy3ye/Kiroku)](https://github.com/dummy3ye/Kiroku/releases/latest)

Private, local-first interstitial journaling for Android, Windows, Linux, and
macOS, built with Flutter.

Kiroku is for the small moment *between* tasks: write a couple of lines about how it went, note what's next, and (optionally) tag how you feel. Over time you get a calm timeline, an hour-by-hour mood map, and a browsable history — all on your device.

> Kiroku (記録) means "record".

## What it does

- **Quick check-ins** — note how a task went and what is next, with an optional mood.
- **A living timeline** — review today's entries or enable Infinitum to browse all days in one feed, with separate day headings and a choice of newest-first or oldest-first order.
- **Mood review** — see time-weighted mood patterns across the day.
- **Journal history** — browse prior days and open their entries.
- **Task routines** — create one-time, daily, or weekly tasks, track multiple completions, and schedule independent local reminders.
- **Your look** — choose from curated light and dark themes, system appearance, and title fonts.
- **Take your data with you** — export the journal as readable Markdown or JSON.
- **Private by design** — no accounts, analytics, ads, or runtime network requests. Journal data stays in a local SQLite database on each device.

## Install

Download the Android APK or a desktop archive and release notes from [GitHub Releases](https://github.com/dummy3ye/Kiroku/releases/latest). To install the Android app from a computer with ADB:

```bash
adb install -r kiroku-v0.2.0.apk
```

The initial release APK is signed with the CI debug key and is intended for direct testing, not Play Store distribution. If Android rejects an update because the installed copy has a different signing key, export your journal before uninstalling; uninstalling clears local app data.

## Build

Requirements: Flutter stable (3.47 or newer). Android builds also need JDK 17
and Android SDK 36 (minimum Android API 26). Windows builds need Visual Studio
with the Desktop development with C++ workload; Linux builds need Clang, CMake,
Ninja, GTK 3 development files, and SQLite development files; macOS builds need
Xcode.

```bash
flutter pub get
flutter analyze
flutter test --concurrency=1
flutter build apk --debug
```

Build a desktop target on its native OS:

```bash
flutter build windows --release
flutter build linux --release
flutter build macos --release
```

Desktop builds keep `kiroku.db` in that OS's application-support directory.
Each computer has its own database; there is no sync. Markdown and JSON exports
contain check-ins only, not a full database backup or task/settings data. Do not
copy the live database while Kiroku is open. Desktop exports open a native save
dialog. Controls can be reached with Tab and activated with Enter or Space.

macOS schedules reminders through its notification service up to 30 days ahead;
open Kiroku periodically to refresh that schedule. Windows and Linux use an
in-process reminder scheduler, so Kiroku must remain open for desktop reminders
to fire. Windows toast delivery requires a Start Menu shortcut registered with
Kiroku's AppUserModelId; Kiroku creates this shortcut on first launch.
macOS may ask for notification permission. Linux notification appearance and
capabilities depend on the desktop environment. Release archives are portable
builds, not signed installers.

The same common tasks are available through the root `Makefile`:

```bash
make setup
make check
make debug-apk
make install
```

Install the debug APK on a connected device:

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Or run it directly:

```bash
flutter run
```

### Testing on Waydroid

Waydroid starts landscape. `scripts/waydroid-portrait.sh` sets a portrait
display (`persist.waydroid.width/height`) and fits the app window to it on
Hyprland. Run it again after launching the app if the window was recreated.

```bash
scripts/waydroid-portrait.sh
```

### Development container and VS Code

Open the repository in a Dev Container or Codespace to build the Flutter stable
environment from `.devcontainer/Dockerfile`; it includes `pre-commit` and the
preconfigured Dart/Flutter extensions. VS Code also includes launch and task
configurations for running, analyzing, testing, and building Kiroku.

The project is a Flutter/Dart app. `pubspec.yaml` defines the shared Flutter
package, while the platform runner directories hold native host/build settings.

For local commits, install the optional hooks:

```bash
pipx install pre-commit
pre-commit install
pre-commit run --all-files
```

## Tech

- Dart + Flutter (Material widgets, custom-painted icons, app-specific theming)
- Android app (`com.kiroku.app`) and Windows, Linux, and macOS desktop runners
- SQLite via `sqflite` (no backend, no network at runtime)
- Min SDK 26 / Target SDK 36

## Project layout

```
lib/
  main.dart            startup, database and settings
  data/db.dart         SQLite schema, migrations, queries
  model/               check-in, mood, and task models
  review/              pure mood-map calculations
  tasks/               task rules and local reminder bridge
  ui/                  themes, components, and screens
test/                  unit and widget tests
test/fixtures/         test-only sample journal entries
android/               Flutter Android host and native alarm receivers
windows/, linux/, macos/ Flutter desktop hosts
legacy/                archived Kotlin + Jetpack Compose app
```

## Privacy

Kiroku makes **no** network requests at runtime and includes **no** analytics or third-party SDKs that phone home. Your check-ins never leave your device unless you export them yourself.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for development guidance and
[SUPPORT.md](SUPPORT.md) for bug reports and help. Please read
[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) and the [security policy](SECURITY.md)
before opening an issue.

## License

[MIT](LICENSE)
