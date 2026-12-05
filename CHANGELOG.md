# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project aims to follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.2.0] - 2026-12-05

### Changed
- Rewrote the app in Dart + Flutter. The previous Kotlin + Jetpack Compose
  implementation is archived under `legacy/`.
- Replaced the Kotlin `SQLiteOpenHelper` layer with `sqflite`; the existing
  check-in data and settings are retained through versioned database upgrades.
- Regenerated the Android host as a Flutter project; the adaptive app icon is
  preserved.
- Redesigned the Tasks and New task screens to use Kiroku's theme-driven,
  journal-like visual language.
- Added Infinitum day grouping and a persisted newest-first / oldest-first
  preference for its timeline.

### Added
- One-time, daily, and weekly task routines with multiple independent clock-time
  reminders and local notifications.
- Check-in editing, a smoother latest-entry animation, and persisted display
  preferences.
- Markdown and JSON journal exports, curated themes, and test-only four-day
  timeline fixtures.
- Flutter CI, release automation, VS Code configuration, and a Dev Container.
- Unit and widget tests for mood-map math, reminders, task behavior, and
  Infinitum timeline behavior.

### Fixed
- Load the Today feed after inherited settings are available, avoiding an
  intermittently blank screen during startup.
- Use the light Sage palette for the standard Android launcher icon.

## [0.1.0] - 2026-12-05

### Added
- Local-first interstitial check-ins with two prompts and an optional mood.
- Real-feeling mood set: Calm, Good, Okay, Drained, Anxious, Sad, Angry.
- Today timeline and hour-by-hour mood map.
- History view and day detail.
- Light/Dark/System appearance with curated themes.
- Export to Markdown and JSON.
- Vector-drawn icons and adaptive app icon.
- Kotlin + Jetpack Compose Android app (SQLite, no network, no analytics).
