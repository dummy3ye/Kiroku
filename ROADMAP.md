# Roadmap — Kiroku

Ported from Trunk (Expo/React Native) → Kotlin + Jetpack Compose → Flutter/Dart.

## Done (v0.2 Flutter port)
- [x] Project scaffold (Flutter, single-platform Android app, SQLite via `sqflite`)
- [x] Archive the Kotlin + Compose implementation under `legacy/`
- [x] Data model + SQLite (`checkins`, `settings`) with change tick
- [x] Moods (calm/good/okay/drained/anxious/sad/angry + legacy low/great) with canonical colors/icons
- [x] Curated light and dark themes with light/dark/system mode and font choice
- [x] Today screen: timeline + "Check in" FAB + empty state
- [x] Check-in screen: text + optional mood, <= 2 taps + typing
- [x] Review screen: hour-by-hour mood map + time-weighted percentages
- [x] History screen: days grouped by month, mood strip, open past day
- [x] Day screen: timeline + mood map for a past day
- [x] Optional Infinitum setting: show all check-ins in a day-separated,
      scrollable Today timeline with a persisted newest-first/oldest-first
      order; smooth latest-entry insertion; realistic four-day preview entries
      are test fixtures only
- [x] Edit and delete a check-in
- [x] Settings: theme picker, stats, export as Markdown and JSON (share sheet)
- [x] Custom-painted icons and adaptive app icon
- [x] Unit tests for the pure mood-map math
- [x] Motion parity with the Kotlin app: fade/scale day route, slide-up
      check-in, crossfaded tabs, bouncy press feedback, animated mood,
      theme and timeline states
- [x] Task routines with multiple independent clock-time reminders, at-time or
      15-minute notifications, recurring schedules, and a keyboard-stable,
      theme-driven editor
- [x] Redesigned task list with daily progress, clear task sections, and themed
      task rows
- [x] `flutter analyze` clean, all 25 tests pass, and `flutter build apk --debug`
      produces a working APK (Flutter 3.50.2 / Dart 3.14.2)
- [x] GitHub CI, tag-based APK release workflow, pre-commit hooks, and
      VS Code/Dev Container configuration with a project Dockerfile, handy
      Makefile commands, support guidance, citation metadata, code ownership,
      and GitHub Sponsors configuration

## Next
- [ ] Confirm data survives app restart / process death on a real device
- [ ] Accessibility pass (semantics labels, touch targets, contrast)
- [ ] Drop `share_plus` 10.x or upgrade it: it applies KGP, and Flutter warns that
      future versions will reject plugins that do (Built-in Kotlin migration)
- [ ] Optional: backup/import (JSON)

## Notes
- Port created 2026-12-05. Verified locally with Flutter 3.50.2, JDK 17,
  compile/target SDK 36, min SDK 26. CI uses the stable channel.
- Kept logic faithful to the Kotlin port: mood-map rule is identical (mood lasts until the next rated check-in, or "now" for today; time-weighted).
- `scripts/waydroid-portrait.sh` sets Waydroid's portrait resolution and fits the app window for device testing.
- Legacy moods `low` and `great` still resolve for old check-ins but are not offered in the picker — same as the Kotlin app.
