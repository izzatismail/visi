# ADR-005: Recap video and themes

Status: **Approved (2026-12-30)**, TASK-017. Sources: [research log](../RESEARCH-LOG.md). Text added by TASK-018, including its changes: **Approved (2026-12-30), TASK-018**. Section "Month pictures": **Proposed (TASK-019), awaiting user approval**.

## Decision

### Three parts, the same on both platforms
1. **Timeline** (`BuildRecapTimelineUseCase`, in domain): turns a year and the user's choices into a list of scenes with start and end times. Pure logic, checked against shared fixtures.
2. **Renderer**: draws the frame for a given time on a canvas. Android `Canvas`; iOS Core Graphics and Core Text. It knows scenes and theme data, nothing about the app.
3. **Two users of the renderer**: the preview draws it live on screen; the exporter sends each frame to the encoder. The preview therefore shows what will be saved (REC-10).

### Encoders
| | Android | iOS |
|---|---|---|
| Encoder | Media3 Transformer 1.11.2, frames from a `CanvasOverlay` | `AVAssetWriter` with pixel buffers |
| Output | MP4, H.264, 30 frames a second, standard colour, no audio track (REC-11) | Same |
| Size | 1080 x 1920 or 1080 x 1080 | Same |
| Bit rate | About 6 Mbit/s, set after the spike | Same |

`CanvasOverlay` is marked unstable in Media3, so all Media3 code stays in one file and the version is pinned.

**Music later (THM-5):** the timeline has a total length and an empty audio slot. Media3 takes a second sequence and `AVAssetWriter` a second input. No audio code ships now.

### Timing (seconds)
Transitions are inside these times. Motion is still to be designed (plan, decision U6).

| Scene | Full | Short |
|---|---|---|
| Intro | 3 | 2 |
| Month | 5 with one photo screen, 7 with two, 8.5 with three | 2.3 |
| Summary | 5 for one screen; 3 each if it needs more | none |
| Message | 4 if on | none |

- Full year, one screen a month: 68 s. Worst case, nine photos a month in square (three screens of three), three summary screens and a message: 118 s. Both are inside 1 to 2 minutes (REC-3), and every photo screen lasts at least 2.3 s (REC-21).
- Short, 12 months: 29.6 s (REC-4).
- Photo screens hold up to 5 photos in vertical and 3 in square, as in the mockups.

### Themes (THM-1, THM-3, THM-4)
- One JSON file per theme in `shared/themes/`: colours, fonts, corner sizes, card edge, gaps, placeholder colours, transition type. Values are those in DESIGN-SYSTEM.md.
- Unknown or missing keys fail the unit tests, not the user.
- Every theme is asked for through `IsStyleUnlockedUseCase`, which returns yes. No billing code.
- App colours never read these files (THM-7).

### Fonts in video
Text the theme font lacks goes to Plus Jakarta Sans, then the system font (ADR-001). Whether each renderer does this by itself is unverified and is spike S1.

### Leaving the app during export
Export runs while the app is open, and the screen stays on. If the phone stops it in the background, S16 shows the failed state with Retry; no data changes (REC-18). The unfinished file is in temporary storage and is deleted.

### Saving and sharing (REC-18)
- Android: into the phone's gallery through MediaStore. iOS: into Photos with add-only permission, which shows a system question. If refused, Share still works.
- Sharing uses the system share sheet with the temporary file.

### Month pictures
**Proposed (TASK-019), awaiting user approval**. Details: [ADR-008](ADR-008-month-picture.md).
- The renderer is built as parts (cropped photo, goal card, result chip, highlight line, placeholder) that take a rectangle, a text size and a theme, so the month picture uses the same drawing with its own layout.
- Text lines use the real height of fallback fonts, in videos too. Spike S1 did not do this.
- Saving, sharing and temporary files for videos follow the rules in ADR-008, sections 5 and 6, with `Movies/Visi` and `work/video/`. A video is too large for memory, so it is always written to a temporary file first.

## Spike S1 results (TASK-018)
Run 2026-12-30 on **emulators and simulators only** (user decision), no real device. The spike code is throwaway and is not in this branch. A 60 s, 1080 x 1920, 30 frames a second, H.264 video without audio, three themes.

| Target | Result | Export time (Minimal / Warm / Dark) |
|---|---|---|
| Android API 37 emulator | Passed | 29.2 / 28.6 / 26.7 s |
| Android API 30 emulator | Passed | 25.6 / 25.9 / 25.4 s |
| **Android API 29 emulator** | **Failed: no usable video** | none |
| iOS 26.0 simulator | Passed | 18.2 / 24.3 / 21.5 s |
| iOS 27.3 simulator | Passed | 41.4 / 25.9 / 22.7 s (the first just after a cold boot) |

The times say little about phones: the iOS Simulator encodes on the Mac and the Android emulator used a software encoder. Gallery playback was seen for all three videos on API 30 and 37, and for the Dark video only on both iOS versions.

**Android 10 video is unverified** (it is the minimum version). On the API 29 emulator Media3 failed with an encoding error, a hand-written `MediaCodec` path with YUV buffers (not the OpenGL path under "Alternatives") gave blank green frames, and the system's own `screenrecord` also failed. A fault in the emulator is inferred, not proven. A pass on API 30 does not verify Android 10. Carried to B13.

**Offline:** on Android, Wi-Fi and mobile data were off. **On iOS, offline was not tested with the network off:** the simulators keep the Mac's network; the spike code makes no network calls.

**Approved (2026-12-30), TASK-018** (P9): if B13 cannot show a working Android 10 export, the minimum version or the feature goes back to the user.

Findings for the build:
- **Portrait output:** Media3 writes 1920 x 1080 with a rotation flag unless `setPortraitEncodingEnabled(true)` is set. With it the file is 1080 x 1920, as "Output" above requires.
- **Fallback fonts** (answers "Fonts in video"): Android needs only `Typeface.CustomFallbackBuilder`, iOS only a cascade list of Plus Jakarta Sans and the system's default list. Splitting text into runs by hand was not needed.
- A typed tick uses the system font: heavy on Android, thin on iOS. On iOS the system Tamil font looks clearly smaller than the other text in the highlight line.
- At a 6 Mbit/s target, files were about 41 to 44 MB (5.5 to 5.8 Mbit/s measured on Android).
- The Media3 path was enough on API 30 and 37. Media3 1.11.2, AGP 9.5.3 and Kotlin 2.5.0 build together.

## Alternatives

| Option | Why not |
|---|---|
| `MediaCodec` and OpenGL by hand (Android) | No library, but we would own the encoder differences between phone makers. Fallback if spike S1 fails |
| FFmpeg | Large, and its licence and codec terms are a burden |
| Recording the screen or SwiftUI and Compose views | Depends on screen size and live timing |
| Rendering in a Lottie template | Cannot lay out photos and long text reliably |
| HEVC | Smaller files, but less certain to play after sharing |

## Consequences
- Two renderers must match the same mockups. Reference frames are compared by eye on both; text will differ slightly.
- Media3 brings its player module too: about 4.5 MB of library files before shrinking.
- Speed on older phones is unverified. Target for spike S1: a 60 s video in under 60 s on the test devices.
