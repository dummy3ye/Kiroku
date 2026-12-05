# legacy/ — archived Kotlin implementation

This directory holds the previous Android implementation of Kiroku, written in
Kotlin with Jetpack Compose (v0.1.0). It is kept for reference and history only.

The maintained app now lives in the repository root and is written in Dart +
Flutter. Do not add features or fixes here — port them to the Flutter app instead.

## What's here

```
app/                     Android application module (Kotlin + Compose)
gradle/                  Gradle wrapper
build.gradle.kts         root Gradle build
settings.gradle.kts      Gradle settings
gradlew, gradlew.bat     wrapper scripts
gradle.properties        Gradle properties
AGENTS.md                the old agent instructions
android-ci.yml           the old GitHub Actions workflow
```

The original code layout:

```
app/src/main/java/com/kiroku/app/
  MainActivity.kt        entry: theme + navigation
  data/Db.kt             SQLite schema + queries + change tick
  model/                 CheckIn and Mood models
  review/Review.kt       pure mood-map math
  ui/Theme.kt            8 themes + theme resolution
  ui/Format.kt           date/time formatting
  ui/components/         icons, timeline, day review, check-in sheet
  ui/screens/            Today, Review, History, Settings, Day, Check-in
```

## Building it (not required for the Flutter app)

It expects JDK 17 and Android SDK platform 35. The Gradle wrapper may need to be
regenerated on the target machine (`gradle wrapper`), and `local.properties`
must point at your Android SDK.

```bash
cd legacy
./gradlew :app:assembleDebug
./gradlew :app:lintDebug
```
