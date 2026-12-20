<div align="center">
  <img src="assets/cutpro.png" alt="CutPro" width="100">
  <h1>CutPro</h1>
  <h3>Make every frame count.</h3>
  <p>Mobile video editing. Precise creative control. On-device intelligence.</p>
  <p>
    <a href="https://github.com/Dev-FarazKhan/CutPro/actions/workflows/cutpro-checks.yml"><img src="https://github.com/Dev-FarazKhan/CutPro/actions/workflows/cutpro-checks.yml/badge.svg?branch=main" alt="Build checks"></a>
    <img src="https://img.shields.io/badge/Android-101820?style=flat-square&amp;logo=android&amp;logoColor=3DDC84" alt="Android">
    <img src="https://img.shields.io/badge/Flutter-3.47.4-101820?style=flat-square&amp;logo=flutter&amp;logoColor=06B6D4" alt="Flutter">
    <img src="https://img.shields.io/badge/Dart-3.13.3-101820?style=flat-square&amp;logo=dart&amp;logoColor=06B6D4" alt="Dart">
    <img src="https://img.shields.io/badge/Status-In%20development-0891B2?style=flat-square" alt="In development">
  </p>
  <p><a href="#the-cutpro-experience">Experience</a> &nbsp;·&nbsp; <a href="#creative-toolkit">Features</a> &nbsp;·&nbsp; <a href="#engineering">Architecture</a> &nbsp;·&nbsp; <a href="#getting-started">Installation</a> &nbsp;·&nbsp; <a href="#quality--roadmap">Roadmap</a></p>
</div>

---

## The CutPro experience

A touch-first Android studio for turning raw footage into finished stories — from media import and multi-track editing to captions, color, sound and Gallery export.

<table align="center">
  <tr>
    <td width="33%" align="center"><a href="docs/screenshots/sign-in.webp"><img src="docs/screenshots/framed-sign-in.svg" width="220" alt="Sign in: email, Google or guest"></a></td>
    <td width="33%" align="center"><a href="docs/screenshots/export-settings.webp"><img src="docs/screenshots/framed-export-settings.svg" width="220" alt="Export workspace"></a></td>
    <td width="33%" align="center"><a href="docs/screenshots/export-resolution.webp"><img src="docs/screenshots/framed-export-resolution.svg" width="220" alt="Output resolution"></a></td>
  </tr>
</table>

<p align="center"><a href="docs/screenshots/README.md"><strong>Explore the complete Android gallery →</strong></a><br><sub>Real baseline Android screenshots in presentation frames. Click a card for the original capture.</sub></p>

## Creative toolkit

**Everything you need to shape your next video.**

- **Timeline** — Trim, split, reverse, freeze, reorder & undo.
- **Auto captions** — On-device transcription, word timing & SRT.
- **Text & typography** — Custom fonts, animated titles & overlays.
- **Audio** — Mix tracks, reduce noise & control volume.
- **Color & effects** — Filters, curves, LUTs & color correction.
- **Motion** — Keyframes, transitions, speed curves & transforms.
- **Projects** — Starter templates, local drafts & project recovery.

[Explore the full feature matrix →](EDITOR_VERIFICATION_MATRIX.md)

## On-device intelligence

**Whisper.cpp** · Speech recognition  
**LiteRT / MediaPipe** · Image inference & person segmentation  
**RNNoise** · Audio noise reduction

<sub>Speech models require an initial download. Firebase account services require connectivity. Model performance and accuracy vary by device and media.</sub>

## Export your way

<div align="center">

<h3>Up to 4K &nbsp; · &nbsp; Up to 120 fps at 1080p or below &nbsp; · &nbsp; MP4 / H.264</h3>

**6 aspect ratios** &nbsp;·&nbsp; **Auto or manual bitrate** &nbsp;·&nbsp; **Android Gallery**

</div>

<sub>Selectable settings, subject to device and encoder support. 90/120 fps export is experimental and restricted to 1080p or below; motion interpolation can be CPU-intensive. Not every combination has been verified on Android hardware.</sub>

## Engineering

```mermaid
flowchart LR
    A["Flutter UI"] --> B["Timeline & project state"]
    B --> C["Preview & composition"]
    B --> D["Audio & captions"]
    D --> N["On-device AI"]
    C --> R["FFmpeg renderer"]
    D --> R
    R --> G["Android Gallery"]
```

<sub>Conceptual architecture.</sub>

**Built with** Flutter, Dart, Kotlin, C/C++, FFmpeg, Whisper.cpp, LiteRT, MediaPipe, RNNoise and Firebase.

`lib/` App & editor · `android/` Native runtime · `assets/` Creative resources · `test/` Regression tests · `docs/` Engineering records

## Getting started

**Requirements:** Flutter 3.47.4 / Dart 3.13.3 (tested baseline), Android SDK, compatible JDK/Gradle, Android NDK, CMake 3.22.1 and an Android device or emulator.

```bash
git clone https://github.com/Dev-FarazKhan/CutPro.git
cd CutPro
flutter doctor
```

Configure your own Firebase Android app (`com.example.cutpro`), authentication providers and Firestore. Add `android/app/google-services.json` and register signing fingerprints for Google Sign-In. Firebase initializes before guest entry; private credentials and signing keys are excluded from Git.

```bash
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d <android-device-id>
```

<details>
<summary><strong>Build an Android APK</strong></summary>

```bash
flutter build apk --debug
```

Output: `build/app/outputs/flutter-apk/app-debug.apk`. Updating an installed app requires matching signing credentials. Media regression tests may require local FFmpeg.

</details>

## Latest source archive coverage

The provided December 20 CutPro project ZIP has been reconciled against GitHub: **all 1,973 shareable file paths are present** in the repository, including 54 Flutter source and 76 original test files. The remaining 20 ZIP entries are generated or local-machine files and are deliberately excluded. The current repository intentionally retains 41 files whose contents differ from the ZIP because of subsequent development; this is not a byte-identical snapshot or production release certification.

[Read the file-by-file reconciliation and exclusions](docs/FINAL_ARCHIVE_RECONCILIATION_2026-12-20.md) · [Reproduce the check locally](tool/audit_source_archive.py)

## Quality & roadmap

### Experimental — 120 FPS Motion Boost

The export screen now offers **90 and 120 fps at 1080p or lower**, with a choice between standard frame conversion and FFmpeg motion-compensated interpolation. Interpolated frames are synthesized rather than native camera frames. Existing source audio is copied from the staging render.

<sub>Still awaiting physical-device validation of temporal artifacts, timing, audio synchronization, thermal behavior, cancellation and encoder compatibility. High-cadence export is not release-cleared.</sub>

- **Static analysis:** No issues reported (Dec 14, 2026).
- **Android debug build:** Successful, developer-reported.
- **Device smoke checks:** 7/7 basic checks reported passing on Android 17.
- **Release acceptance:** In progress.

[Live CI](https://github.com/Dev-FarazKhan/CutPro/actions) · [Device results](docs/ANDROID_SMOKE_RESULTS_2026-12-14.md) · [Roadmap](ROADMAP_STATUS.md) · [Changelog](CHANGELOG.md)

<details>
<summary><strong>Project documentation & development notes</strong></summary>

- [Development plan](docs/DEVELOPMENT_PLAN.md)
- [Implementation report](IMPLEMENTATION_REPORT.md)
- [Verification matrix](EDITOR_VERIFICATION_MATRIX.md)
- [Archive provenance](docs/ARCHIVE_IMPORT.md)
- [Dependencies & licensing](DEPENDENCIES_AND_LICENSES.md)
- [Contributing](CONTRIBUTING.md)

CutPro is an Android-first academic project in active development. Initial history includes reconstructed snapshot imports, not recovered original chronology. No blanket open-source license has been selected; review dependency and asset licensing before redistribution. Production signing and release clearance remain pending.

</details>

---

<div align="center">

<img src="assets/cutpro.png" width="42" alt="CutPro">

**Make every frame count.**

Developed by [Muhammad Faraz Khan](https://github.com/Dev-FarazKhan) · [Report an issue](https://github.com/Dev-FarazKhan/CutPro/issues)

</div>
