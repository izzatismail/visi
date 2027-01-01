# Visi Android

Root rules: `../CLAUDE.md`. Design of the code: `../docs/android/ARCHITECTURE.md`. Setup and emulators: `../docs/android/DEVELOPMENT.md`.

## Commands
Run from `android/`, with `JAVA_HOME` (JDK 21) and `ANDROID_HOME` set. Never commit `local.properties`.

1. Wrapper jar, always before the first `./gradlew`:
   `echo "497c8c2a7e5031f6aa847f88104aa80a93532ec32ee17bdb8d1d2f67a194a9c7  gradle/wrapper/gradle-wrapper.jar" | shasum -a 256 -c -`
2. `python3 ../scripts/check-strings.py`, `python3 ../scripts/check-shared.py` and `python3 -m unittest discover -s ../scripts`
3. `scripts/check-sources.sh`
4. `./gradlew --no-daemon spotlessCheck` (fix with `spotlessApply`)
5. `./gradlew --no-daemon :app:lintDebug :domain:test :app:testDebugUnitTest`
6. `./gradlew --no-daemon :app:assembleDebug :app:compileDebugAndroidTestKotlin :app:assembleRelease`
7. `scripts/check-manifest.sh` (after the release build)
8. Emulator tests: `./gradlew --no-daemon :app:connectedDebugAndroidTest` (uninstalls the app and its data)

## Rules
- `:domain` is plain Kotlin. ViewModels call use cases only; wiring is in `AppContainer`.
- Screens use the tokens and components in `ui/design`, not raw values. A shared font or artwork file changes together with `../shared/checksums.sha256`.
- On-screen text goes in `values/` and `values-ms/` with the same key as iOS. Month names are our own strings.
- A new permission or exported component must be approved before it is added to `manifest-allowlist.txt`.
- No log calls outside the debug source set. No networking outside `data/backup`.
- Backup rules (`res/xml/`) follow ADR-006 section 1. Do not change them without that ADR changing.
- **Run the release build on an emulator when dependencies or build settings change.** A release build can compile and still crash at start (R8).
- Nothing may cast to `VisiApplication` in code that can run during a backup.
