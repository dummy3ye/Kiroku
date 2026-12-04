# Roadmap — Kiroku

Ported from Trunk (Expo/React Native) to Kotlin + Jetpack Compose.

## Done (v0.1 port)
- [x] Project scaffold (Gradle, single-module Android app, Compose)
- [x] Data model + SQLite (`checkins`, `settings`) with change tick
- [x] 6 moods (low/drained/okay/calm/good/great) with canonical colors/icons
- [x] 5 themes (plum, sage, paper, ink, midnight) with theme switcher
- [x] Today screen: timeline + "Check in" FAB + empty state
- [x] Check-in sheet: text + optional mood, <= 2 taps + typing
- [x] Review screen: hour-by-hour mood map + time-weighted percentages
- [x] History screen: days grouped by month, mood strip, open past day
- [x] Day screen: timeline + mood map for a past day
- [x] Settings: theme picker + export everything as JSON (share sheet)
- [x] Long-press a check-in to delete it

## Next
- [ ] Verify build on a machine with Android SDK (`./gradlew :app:assembleDebug`)
- [ ] Add a real app icon
- [ ] Confirm data survives app restart / process death on device
- [ ] Add DB migration scaffolding test / schema version bump docs as needed
- [ ] Accessibility pass (content descriptions, touch targets, contrast)
- [ ] Optional: edit a check-in
- [ ] Optional: backup/import (JSON)

## Notes
- Port created 2026-12-05. Build not executed in this environment (Android SDK/Gradle wrapper may be absent); needs verification on a dev machine with Android toolchain.
- Kept logic faithful to Trunk: mood-map rule is identical (mood lasts until next rated check-in, or "now" for today; time-weighted).
