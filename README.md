# Visi: Monthly Goals Journal

A native mobile app for vision board journaling: set a goal for each month, journal with notes and photos, and look back at the year in an exportable video. "Visi" means "vision" in Malay.

Status: in development, not yet released. Both apps are in version 1 and launch on the same day.

- Product brief: [docs/00-overview/PROJECT-BRIEF.md](docs/00-overview/PROJECT-BRIEF.md)
- Android app: `android/` ([setup and commands](docs/android/DEVELOPMENT.md))
- iOS app: `ios/` ([setup](docs/ios/DEVELOPMENT.md), [commands](ios/CLAUDE.md#commands))

## Build the Android app
Needs JDK 21 and Android SDK platform 37.1. Set `JAVA_HOME` and `ANDROID_HOME`, check the [Gradle wrapper jar](android/CLAUDE.md#commands), then from `android/`:

```
./gradlew --no-daemon :app:assembleDebug
```

## Build the iOS app
Needs Xcode 27.2 or later. From `ios/`:

```
xcodebuild -project Visi/Visi.xcodeproj -scheme Visi -derivedDataPath build -destination 'generic/platform=iOS Simulator' build
```

Pull requests run the checks in [`.github/workflows/ci.yml`](.github/workflows/ci.yml).

No licence has been chosen yet.
