<div align="center">

<img src="assets/cutpro.png" width="96" alt="CutPro logo">

# CutPro

**Edit. Caption. Create.**

A mobile video editing studio for Android.  
A multi-track creative workspace, native media processing and on-device intelligence.

[![Build checks](https://github.com/farazkhan-lab/CutPro/actions/workflows/cutpro-checks.yml/badge.svg?branch=develop)](https://github.com/farazkhan-lab/CutPro/actions/workflows/cutpro-checks.yml)
![Android](https://img.shields.io/badge/Android-101820?style=flat-square&logo=android&logoColor=3DDC84)
![Flutter](https://img.shields.io/badge/Flutter-3.47.4-101820?style=flat-square&logo=flutter&logoColor=06B6D4)
![Dart](https://img.shields.io/badge/Dart-3.13.3-101820?style=flat-square&logo=dart&logoColor=06B6D4)
![Stage](https://img.shields.io/badge/Stage-In%20development-0891B2?style=flat-square)

[Experience](#the-cutpro-experience) · [Features](#creative-toolkit) · [Architecture](#engineering) · [Installation](#getting-started) · [Roadmap](#quality--roadmap)

<sub>Android-first academic engineering project · Muhammad Faraz Khan</sub>

</div>

---

## The CutPro experience

Import footage, shape your story on a timeline, add expressive text and captions, refine sound and color, then render the result directly to your Android Gallery.

<table>
<tr>
<td width="33%" align="center"><sub>01 / ACCESS</sub><h3>Start creating</h3></td>
<td width="33%" align="center"><sub>02 / OUTPUT</sub><h3>Make it yours</h3></td>
<td width="33%" align="center"><sub>03 / QUALITY</sub><h3>Finish with precision</h3></td>
</tr>
<tr>
<td align="center"><a href="docs/screenshots/sign-in.webp"><img src="docs/screenshots/sign-in.webp" width="230" alt="Email, Google and guest sign-in"></a></td>
<td align="center"><a href="docs/screenshots/export-settings.webp"><img src="docs/screenshots/export-settings.webp" width="230" alt="MP4 export configuration"></a></td>
<td align="center"><a href="docs/screenshots/export-resolution.webp"><img src="docs/screenshots/export-resolution.webp" width="230" alt="Selectable output resolutions"></a></td>
</tr>
<tr>
<td align="center"><strong>Flexible entry</strong><br><sub>Email · Google · Guest</sub></td>
<td align="center"><strong>Export workspace</strong><br><sub>Resolution · FPS · Bitrate</sub></td>
<td align="center"><strong>Resolution control</strong><br><sub>360p to 2160p options</sub></td>
</tr>
</table>

<p align="center"><a href="docs/screenshots/README.md"><strong>Explore the Android screenshot gallery →</strong></a><br><sub>Actual baseline app captures · Click to enlarge · Device capabilities may vary</sub></p>

## Creative toolkit

| | |
| :--- | :--- |
| **Timeline editing** <br> Trim, split, duplicate, reorder, reverse, freeze frames, scene detection, silence review, track controls and undo/redo. | **Text & captions** <br> Styled overlays, custom TTF/OTF fonts, animation, automatic and manual captions, voice entry, timing review and SRT import. |
| **Sound design** <br> Audio mixing, volume, noise reduction and speed/pitch processing. | **Color & effects** <br> Filter previews, visual effects, brightness, contrast, exposure, hue, curves and .cube LUT import. |
| **Motion & layers** <br> Transforms, speed curves, keyframes, transitions, overlays, canvas backgrounds and aspect ratios. | **Project workspace** <br> Media import, local drafts, project recovery, starter templates and an in-app feature guide. |

### On-device intelligence

Selected AI operations run locally: **Whisper.cpp** for speech recognition, **LiteRT / MediaPipe** for image inference and person segmentation, and **RNNoise** for audio noise reduction. Speech models require an initial download; Firebase-backed account services require connectivity. Accuracy and performance depend on the device, model and media.

### Export your way

| Output | Available settings |
| :--- | :--- |
| Format | MP4 / H.264 |
| Resolution | 360p, 480p, 720p, 1080p, 1440p, 2160p |
| Frame rate | 24, 25, 30, 50, 60 fps |
| Bitrate | Auto, 2, 4, 8, 12, 20, 35 Mb/s |
| Canvas | 9:16, 16:9, 1:1, 4:5, 4:3, 21:9 |
| Destination | Android Gallery |

These are development-source capabilities and selectable options, not a guarantee that every output combination works on every handset.

## Engineering

```mermaid
flowchart LR
    A["Flutter UI"] --> B["Project & timeline state"]
    A --> F["Firebase authentication"]
    B --> C["Preview & composition"]
    B --> D["Audio & captions"]
    D --> N["Native on-device AI"]
    C --> R["FFmpeg rendering"]
    D --> R
    R --> G["Android Gallery"]
```

<sub>Conceptual subsystem architecture, not a literal call graph.</sub>

**Stack:** Flutter · Dart · Kotlin · Android SDK/NDK · CMake · C/C++ · FFmpegKit / FFmpeg · Whisper.cpp · LiteRT / MediaPipe · RNNoise · Firebase Authentication · Firestore · GitHub Actions.

| Directory | Responsibility |
| :--- | :--- |
| `lib/` | Application, timeline and creative tools |
| `android/` | Android integration and native runtime |
| `assets/` | Branding, templates and model assets |
| `test/` · `tool/` | Regression tests and verification |
| `docs/` · `.github/` | Engineering records, CI and collaboration |

Android is the current acceptance target; other Flutter platform scaffolding is retained.

## Getting started

**Requirements:** Flutter 3.47.4 / Dart 3.13.3 (tested baseline), Android SDK, compatible JDK/Gradle tooling, Android NDK, CMake 3.22.1 and an Android device or emulator.

```bash
git clone https://github.com/farazkhan-lab/CutPro.git
cd CutPro
flutter doctor
```

Before launching, configure your own Firebase Android app for `com.example.cutpro`, enable the required authentication providers, configure Firestore, and place `google-services.json` in `android/app/`. Register signing fingerprints for Google Sign-In. Firebase initializes before guest entry; credentials and signing keys are deliberately excluded from Git.

```bash
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d <android-device-id>
```

Build a debug APK with `flutter build apk --debug`. Output: `build/app/outputs/flutter-apk/app-debug.apk`. Media regression tests may require local FFmpeg. See the [verification workflow](.github/workflows/cutpro-checks.yml). An installed app requires matching signing credentials for an in-place update.

## Quality & roadmap

| Verification | Recorded status |
| :--- | :--- |
| Static analysis | No issues reported · Dec 14, 2026 |
| Android debug build | Successful · developer-reported |
| Physical-device smoke checks | 7/7 basic checks reported passing · Android 17 |
| Continuous integration | [Live build and test history](https://github.com/farazkhan-lab/CutPro/actions) |
| Full release acceptance | In progress |

Next priorities: project recovery and timeline precision; caption accuracy and synchronization; audio, color and preview/export parity; accessibility, performance and release readiness.

[Development plan](docs/DEVELOPMENT_PLAN.md) · [Detailed roadmap](ROADMAP_STATUS.md) · [Verification matrix](EDITOR_VERIFICATION_MATRIX.md) · [Device smoke results](docs/ANDROID_SMOKE_RESULTS_2026-12-14.md) · [Changelog](CHANGELOG.md)

## Project notes

CutPro is under active academic development. Initial commits were reconstructed from available snapshots, not recovered original Git chronology; see [archive provenance](docs/ARCHIVE_IMPORT.md). No blanket open-source license has been selected. Review [dependency and asset licensing](DEPENDENCIES_AND_LICENSES.md) before redistribution. Production signing and release clearance are pending.

[Contributing](CONTRIBUTING.md) · [Report an issue](https://github.com/farazkhan-lab/CutPro/issues) · [Implementation report](IMPLEMENTATION_REPORT.md)

---

<div align="center">

<img src="assets/cutpro.png" width="42" alt="CutPro">

**Make every frame count.**

Developed by [Muhammad Faraz Khan](https://github.com/farazkhan-lab).

</div>
