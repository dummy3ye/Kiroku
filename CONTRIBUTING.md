# Contributing to Kiroku

Thanks for taking the time to contribute. Kiroku is a small, private, local-first Android app — the best contributions keep it that way.

## Ground rules

- **Local-first and private.** No network requests, no analytics, no telemetry, no third-party SDKs that phone home.
- **No paywalls, no gating, no accounts.** Everything stays free and unlocked.
- **No emoji/glyph icons.** UI icons are custom-painted, not emoji.
- **Small, focused changes.** One thing per pull request. Don't refactor unrelated code.
- **`legacy/` is archived.** It holds the old Kotlin + Jetpack Compose app; don't add features there.

## Getting set up

1. Install the **Flutter SDK** (stable channel), **JDK 17**, and Android SDK platform 36.
2. Clone the repo.
3. Fetch packages and run the app:

   ```bash
   flutter pub get
   flutter run
   ```

4. Build a debug APK:

   ```bash
   flutter build apk --debug
   ```

`android/local.properties` is machine-specific (it points to your SDK) and is **not** committed.
Alternatively, open the repository in its Dev Container or a GitHub Codespace.

## Making a change

1. Create a branch from `master`.
2. Make your change, keeping it focused.
3. Run the checks (see below) and confirm the app still builds.
4. Open a pull request describing *what* changed and *why*.

## Checks

```bash
flutter analyze
flutter test --concurrency=1
flutter build apk --debug
```

Please make sure analyze and tests pass before opening a PR. If you change UI, test in both a light and a dark theme and note anything you couldn't verify on-device.

The repository includes an optional pre-commit configuration. Install it with
`pipx install pre-commit` and `pre-commit install`; run all configured checks
with `pre-commit run --all-files`.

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
