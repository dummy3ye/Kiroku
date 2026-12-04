# Kiroku

Private, local-first interstitial journaling for Android.

Kiroku is for the small moment *between* tasks: write a couple of lines about how it went, note what's next, and (optionally) tag how you feel. Over time you get a calm timeline, an hour-by-hour mood map, and a browsable history — all on your device.

> Kiroku (記録) means "record".

## Features

- **Check-ins, not diaries** — two short prompts ("How did that go?" / "What's next?") and you're back to work.
- **Real-feeling moods** — Calm, Good, Okay, Drained, Anxious, Sad, Angry (not a sterile 1–5 scale).
- **Today timeline** — a clean, time-stamped log of your day.
- **Mood map** — see how your day actually felt, hour by hour.
- **History** — browse past days and their timelines.
- **Themes** — light (Sage, Blush, Latte, Linen) and dark (Plum, Dusk, Forest, Midnight), or follow the system.
- **Export** — your data as readable **Markdown** or a full **JSON** backup.
- **Private by design** — no accounts, no network, no analytics, no ads. Everything stays in a local SQLite database on your phone.

## Screenshots

<!-- Add screenshots to docs/screenshots/ and reference them here. -->
_Placeholder — screenshots coming soon._

## Build

Requirements: JDK 17 and an Android SDK (compile/target 35, min 26). A Gradle wrapper is included.

```bash
./gradlew :app:assembleDebug
```

Install the debug APK on a connected device:

```bash
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

Or open the project in Android Studio and run the `app` configuration.

## Tech

- Kotlin + Jetpack Compose (Material 3)
- Single-module Android app (`com.kiroku.app`)
- SQLite via `SQLiteOpenHelper` (no Room, no backend)
- Min SDK 26 / Target SDK 35

## Project layout

```
app/src/main/java/com/kiroku/app/
  data/        SQLite schema, queries, export
  model/       Check-in and mood models
  review/      pure mood-map math
  ui/          theme + components + screens
```

## Privacy

Kiroku makes **no** network requests and includes **no** analytics or third-party SDKs that phone home. Your check-ins never leave your device unless you export them yourself.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Please read [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) and the [security policy](SECURITY.md) before opening an issue.

## License

[MIT](LICENSE) © Sagittarius
