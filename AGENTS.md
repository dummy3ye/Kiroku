# AGENTS.md — Kiroku

Instructions for AI coding agents working in this repo.
Read this fully before changing anything. Then read `ROADMAP.md`.

## What Kiroku is
A private, local-first **interstitial journaling** app. Between tasks the user writes a short note
(how it went / what's next), optionally tags a mood, and Kiroku turns that into a timeline,
an hour-by-hour mood map, and a browsable history. Single user, single device, no accounts.
Everything is **free and unlocked**. There is no paywall, trial, billing or feature flag. Never add one.

This is the Kotlin (Android, Jetpack Compose) port of the original Trunk (Expo/React Native) codebase.

## Stack
- Kotlin + Jetpack Compose (Material-free custom UI), single-module Android app
- SQLite via `SQLiteOpenHelper` (no Room, no backend, no network calls, no analytics)
- Min SDK 26, target/compile SDK 35

## Commands
```
./gradlew :app:assembleDebug      # build debug APK (requires Android SDK/Gradle)
./gradlew :app:lintDebug          # Android lint
```
(Gradle wrapper may need to be generated on the target machine with `gradle wrapper`.)

## Layout
```
app/src/main/java/com/kiroku/app/
  MainActivity.kt          entry: loads theme, hosts navigation
  data/Db.kt               SQLite schema + all queries + change tick
  model/Mood.kt            4 moods (low/okay/good/great), colors, icons
  model/CheckIn.kt         CheckIn data model
  review/Review.kt         buildReview(): pure mood-map math (no UI)
  ui/Theme.kt              5 themes + KirokuTheme/LocalTheme
  ui/Format.kt             date/time formatting helpers
  ui/components/           Screen, Timeline, CheckInSheet, DayReview
  ui/screens/              Today, Review, History, Settings, Day screens
```

## Data model
`checkins(id, text, mood NULL|low|okay|good|great, created_at ms, day 'YYYY-MM-DD')`
`settings(key, value)`  — e.g. `theme`.
Schema changes: add a migration step in `data/Db.kt` using `PRAGMA user_version`. Never drop user data.

## Mood-map rule (review/Review.kt)
A mood lasts from its check-in until the next *rated* check-in (or "now" for today).
Percentages are time-weighted. Keep this logic pure and unit-testable.

## Design rules
- Calm, editorial, lots of whitespace. Serif for titles, sans for body.
- Colors come from `LocalTheme.current`; mood colors only from `model/Mood.kt`. No hard-coded hex in screens.
- Mood colors: low `#f0875a`, drained `#8a8fa8`, okay `#9b7fd4`, calm `#6fae8a`, good `#4a88d6`, great `#4cc9a0`.
- One primary action per screen. Check-in must stay <= 2 taps + typing.
- Every screen must work in all 5 themes (plum, sage, paper, ink, midnight).

## Rules for agents
1. **Local-first / private**: no network requests, no telemetry, no third-party SDKs that phone home.
2. **No paywalls or gating**, ever.
3. Small, focused diffs. One roadmap item per task. Don't refactor unrelated code.
4. Don't add dependencies unless the roadmap item needs one.
5. Keep DB access in `data/Db.kt`; keep pure logic out of composables.
6. After each task: run the real build/lint check and paste output. If you cannot, say so plainly.
7. If a request is ambiguous, pick the simplest option that matches the design rules and say what you chose.

## Definition of done
Build/lint passes (or you stated exactly why it couldn't be run) · works in at least two themes · no crashes · data survives app restart · ROADMAP.md updated.
