# Visi iOS

Root rules: `../CLAUDE.md`. Design of the code: `../docs/ios/ARCHITECTURE.md`. Setup and simulators: `../docs/ios/DEVELOPMENT.md`.

## Commands
Run from `ios/`. If the active developer directory is the command-line tools, first
`export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.

1. `python3 ../scripts/check-strings.py`, `python3 ../scripts/check-shared.py` and `python3 -m unittest discover -s ../scripts`
2. `scripts/check-sources.sh`
3. `scripts/check-format.sh` (fix with `xcrun swift-format format --in-place --recursive Visi/Visi Visi/VisiTests Visi/VisiUITests VisiKit/Sources VisiKit/Tests`)
4. `swift test --package-path VisiKit`
5. `xcodebuild -project Visi/Visi.xcodeproj -scheme Visi -derivedDataPath build -destination 'generic/platform=iOS Simulator' build-for-testing`
6. `xcodebuild -project Visi/Visi.xcodeproj -scheme Visi -derivedDataPath build -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test`
7. The same on the minimum version: `-destination 'platform=iOS Simulator,name=Visi iOS 26,OS=26.0'` (without `OS=26.0`, `xcodebuild` looks only at the newest iOS and finds nothing)
8. `xcodebuild -project Visi/Visi.xcodeproj -scheme Visi -configuration Release -derivedDataPath build -destination 'generic/platform=iOS Simulator' build`
9. `scripts/check-entitlements.sh` (after the release build)

## Rules
- `VisiDomain` imports Foundation only. View models call use cases only; wiring is in `AppContainer`.
- On-screen text goes in `Visi/Visi/Localizable.xcstrings`, English and Malay, with the same key as Android. Month names are our own strings.
- A new usage text, entitlement, URL type, background mode, extension, App Clip or App Intent must be approved before it is added to `privacy-allowlist.json`. Reading the photo library is never added.
- No logging. No networking outside `Data/Backup`. `check-sources.sh` is a pattern check, not proof of this: review new code for it too.
- The minimum is iOS 26.0. A newer API needs `if #available` and a stated fallback; try changed screens on 26.0.
- Your team ID goes in `Local.xcconfig` (copy `Local.xcconfig.example`), never in the project file. Check the diff of `project.xcproj` after using Xcode's Signing screen.
