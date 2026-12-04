# Contributing to Kiroku

Thanks for taking the time to contribute. Kiroku is a small, private, local-first Android app — the best contributions keep it that way.

## Ground rules

- **Local-first and private.** No network requests, no analytics, no telemetry, no third-party SDKs that phone home.
- **No paywalls, no gating, no accounts.** Everything stays free and unlocked.
- **No emoji/glyph icons.** UI icons are vector-drawn (Canvas), not emoji.
- **Small, focused changes.** One thing per pull request. Don't refactor unrelated code.

## Getting set up

1. Install **JDK 17** and the Android SDK (platform 35).
2. Clone the repo and open it in Android Studio (or use the CLI).
3. Build the debug app:

   ```bash
   ./gradlew :app:assembleDebug
   ```

4. Install on a connected device:

   ```bash
   adb install -r app/build/outputs/apk/debug/app-debug.apk
   ```

`local.properties` is machine-specific (it points to your SDK) and is **not** committed.

## Making a change

1. Create a branch from `main`.
2. Make your change, keeping it focused.
3. Run the checks (see below) and confirm the app still builds.
4. Open a pull request describing *what* changed and *why*.

## Checks

```bash
./gradlew :app:assembleDebug
./gradlew :app:lintDebug
```

Please make sure the build passes before opening a PR. If you change UI, test in both a light and a dark theme and note anything you couldn't verify on-device.

## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org/):

- `feat:` a new feature
- `fix:` a bug fix
- `docs:` documentation only
- `refactor:` code change that neither fixes a bug nor adds a feature
- `chore:` tooling, build, deps, repo maintenance
- `style:` formatting/visual polish (no logic change)

Examples: `feat: add weekly mood summary`, `fix: keep save bar above keyboard`.

## Reporting bugs / requesting features

- Bugs: open an issue using the **Bug report** template.
- Features: open an issue using the **Feature request** template.

## Security

Please do **not** open a public issue for a security vulnerability. See [SECURITY.md](SECURITY.md).
