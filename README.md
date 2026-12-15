<div align="center">

  <img src="assets/cutpro.png" alt="CutPro logo" width="104" />

  <h1>CutPro</h1>

  <p><strong>From raw footage to finished stories.</strong></p>
  <p>A mobile-first video editing studio for Android, built with Flutter, native media processing and on-device AI.</p>

  <a href="https://github.com/farazkhan-lab/CutPro/actions/workflows/cutpro-checks.yml"><img alt="CutPro CI on develop" src="https://github.com/farazkhan-lab/CutPro/actions/workflows/cutpro-checks.yml/badge.svg?branch=develop"></a>
  <img alt="Android" src="https://img.shields.io/badge/Platform-Android-101820?style=flat-square&logo=android&logoColor=3DDC84">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.47.4-101820?style=flat-square&logo=flutter&logoColor=06B6D4">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.13.3-101820?style=flat-square&logo=dart&logoColor=06B6D4">
  <img alt="Development status" src="https://img.shields.io/badge/Stage-Active%20development-06B6D4?style=flat-square">

  <p>
    <a href="#the-studio">Explore the studio</a> &nbsp;·&nbsp;
    <a href="#inside-the-engine">Architecture</a> &nbsp;·&nbsp;
    <a href="#getting-started">Build locally</a> &nbsp;·&nbsp;
    <a href="#development-roadmap">Roadmap</a>
  </p>

  <sub>Academic engineering project · Android-first · Developed by Muhammad Faraz Khan</sub>

</div>

---

## The studio

CutPro brings the creative decisions of video editing into a single touch-oriented workspace. Import footage, shape a story on the timeline, style text and captions, refine sound and color, then render a shareable video without moving between separate editing utilities.

The project explores how a Flutter interface, a structured timeline, native Android components and local inference can work together on a mobile device.

<div align="center">

  <table>
    <tr>
      <td align="center"><strong>01 / Enter</strong></td>
      <td align="center"><strong>02 / Configure</strong></td>
      <td align="center"><strong>03 / Refine output</strong></td>
    </tr>
    <tr>
      <td align="center"><img src="docs/screenshots/sign-in.webp" width="220" alt="CutPro sign-in screen with email, Google and guest options"></td>
      <td align="center"><img src="docs/screenshots/export-settings.webp" width="220" alt="CutPro export workspace"></td>
      <td align="center"><img src="docs/screenshots/export-resolution.webp" width="220" alt="CutPro resolution selector"></td>
    </tr>
    <tr>
      <td align="center"><sub>Account and guest entry</sub></td>
      <td align="center"><sub>Resolution, frame rate and bitrate</sub></td>
      <td align="center"><sub>Flexible output dimensions</sub></td>
    </tr>
  </table>

  <sub>Actual Android baseline captures, supplied December 14, 2026. Not design mockups or proof of exhaustive feature acceptance.</sub>

  <p><a href="docs/screenshots/README.md"><strong>View the complete public screenshot gallery →</strong></a></p>

</div>

## Creative toolkit

| Workspace | Implemented scope |
| :--- | :--- |
| **Projects & media** | Email and Google sign-in, guest entry, local project storage, media import, search, recovery workflows and editable starter templates. |
| **Timeline** | Trim, split, duplicate, reorder, reverse, freeze frame, scene detection, silence review, track controls and undo/redo. |
| **Text & typography** | Text overlays, font selection and TTF/OTF import, styling, position controls and animation options. |
| **Captions** | On-device automatic transcription, editable timed captions, individual-word display, voice and manual caption entry, SRT import and style presets. |
| **Audio** | Audio mixing, volume controls, noise reduction and speed/pitch processing. |
| **Color & effects** | Filter previews, visual effects, brightness, contrast, exposure, hue, curve controls and .cube LUT import. |
| **Motion & composition** | Transform controls, speed curves, keyframes, transitions, overlays, canvas backgrounds and multiple aspect ratios. |
| **Export** | MP4/H.264 output configuration, adjustable resolution, frame rate and bitrate, rendering and saving to Android Gallery. |
| **Feature guide** | Contextual in-app guidance for common editing tools and workflows. |

These are implemented or exposed capabilities in the development source and UI. Device compatibility, accuracy and edge-case behavior vary and remain subject to testing.

### Built for the creative workflow

| 01 — Import | 02 — Edit | 03 — Finish |
| :--- | :--- | :--- |
| Create or reopen a project. Choose footage and canvas ratio. | Arrange clips, add text and captions, adjust motion, color and audio. | Choose output settings, render the composition and save to Gallery. |

## On-device intelligence

CutPro integrates local inference for selected media tasks rather than requiring a remote AI service for every editing operation.

| Component | Role |
| :--- | :--- |
| **Whisper.cpp** | Native speech recognition with downloadable multilingual Tiny, Base and Small models; timing alignment where memory permits. |
| **LiteRT / MediaPipe** | Local image inference and person segmentation capabilities. |
| **RNNoise** | Noise-reduction model used in the audio processing pipeline. |

Speech models may require an initial download. Local AI processing does not mean the entire app is offline: Firebase-backed authentication and other network-dependent operations still require connectivity. Caption accuracy and resource usage depend on the model, input and device.

## Export workspace

The current interface exposes these output settings:

| Parameter | Available selections |
| :--- | :--- |
| Container / video codec | MP4 / H.264 |
| Resolution | 360p · 480p · 720p · 1080p · 1440p · 2160p |
| Frame rate | 24 · 25 · 30 · 50 · 60 fps |
| Video bitrate | Automatic · 2 · 4 · 8 · 12 · 20 · 35 Mb/s |
| Canvas ratio | 9:16 · 16:9 · 1:1 · 4:5 · 4:3 · 21:9 |
| Destination | Android Gallery |

<div align="center">
  <img src="docs/screenshots/export-frame-rate.webp" alt="Frame rate options" width="200" />
  &nbsp;&nbsp;
  <img src="docs/screenshots/export-bitrate.webp" alt="Video bitrate options" width="200" />
</div>

Higher resolutions and frame rates are selectable options, not a guarantee of successful rendering on every handset. Exact output metadata, audio synchronization and performance are part of ongoing validation.

## Inside the engine

A conceptual view of the major subsystems, not a literal call graph:

```mermaid
flowchart TD
    U["Flutter / Dart · Creative workspace"] --> P["Project and media management"]
    U --> T["Timeline and editor state"]
    P --> T
    T --> V["Preview and visual composition"]
    T --> A["Audio and caption workflows"]
    U --> F["Firebase · Account services"]
    A --> N["Android native AI · Whisper / LiteRT / RNNoise"]
    T --> R["FFmpeg · Media rendering"]
    V --> R
    A --> R
    R --> G["MP4 output · Android Gallery"]
```

### Engineering stack

| Layer | Technology |
| :--- | :--- |
| Application interface | Flutter, Dart, Material widgets |
| Android integration | Kotlin, Gradle, Android SDK, NDK, CMake |
| Native processing | C/C++, FFmpegKit, FFmpeg |
| AI inference | Whisper.cpp, LiteRT, MediaPipe segmentation, RNNoise |
| Account services | Firebase Authentication, Cloud Firestore, Google Sign-In |
| Verification | Flutter tests, Android JVM tests, GitHub Actions, Windows verification tooling |

### Repository map

```text
CutPro/
├── lib/                    # Flutter application and editor logic
├── android/                # Android integration and native runtime
├── assets/                 # Branding, templates and local model assets
├── test/                   # Flutter regression and widget tests
├── tool/                   # Local verification utilities
├── docs/                   # Engineering records and screenshot gallery
├── .github/                # CI, issue and pull request templates
├── pubspec.yaml            # Application dependencies
└── README.md               # Project overview and onboarding
```

Auxiliary Flutter platform scaffolding is retained in the repository; Android is the current development and acceptance target.

## Getting started

### 1. Prepare your environment

Use the tested development baseline: Flutter 3.47.4 with Dart 3.13.3, Android SDK, Android Studio or VS Code, compatible JDK/Gradle tooling, Android NDK and CMake 3.22.1. The Gradle configuration targets Java 17 bytecode. Install an Android emulator or connect a physical handset with USB debugging enabled.

### 2. Clone the source

```bash
git clone https://github.com/farazkhan-lab/CutPro.git
cd CutPro
```

The `main` branch contains reviewed changes; use `git switch develop` to inspect ongoing development.

### 3. Configure Firebase locally

Create your own Firebase Android application for the package ID `com.example.cutpro`. Enable the relevant authentication providers and configure Firestore and Google Sign-In as needed. Place your own `google-services.json` in `android/app/`. Register the appropriate signing certificate fingerprints for Google Sign-In.

The current app initializes Firebase at launch, including before guest entry. A clean clone requires this local configuration. Project-specific credentials, signing keys and machine-specific files are intentionally excluded. Do not commit them.

### 4. Resolve dependencies, verify and launch

```bash
flutter doctor
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d <android-device-id>
```

For a local Android debug APK:

```bash
flutter build apk --debug
```

Output: `build/app/outputs/flutter-apk/app-debug.apk`

Media regression tests may need a local FFmpeg executable; see the [CI workflow](.github/workflows/cutpro-checks.yml) and [Windows verification script](tool/verify_windows.ps1). Install the optional speech model from the app before using offline transcription. A debug APK is for testing, not a signed production release. Upgrading an existing installation requires a matching signing certificate.

## Quality and verification

| Evidence | Recorded outcome |
| :--- | :--- |
| Flutter static analysis | No issues reported on December 14, 2026 |
| Android debug build | Successful, developer-reported |
| Physical Android smoke checks | Seven of seven basic checks reported passing on Android 17 / API 37 |
| CI | See the live [GitHub Actions history](https://github.com/farazkhan-lab/CutPro/actions) |
| Full regression and release acceptance | Ongoing |

The smoke checks covered existing saved projects, updated sign-in branding, recent-project ordering, auto captions, text editing, export and saving to Gallery. These are developer-reported outcomes, not an independent certification or a claim that all configurations work.

- [Physical-device smoke results](docs/ANDROID_SMOKE_RESULTS_2026-12-14.md)
- [Android acceptance test plan](docs/ANDROID_SMOKE_TEST_PLAN.md)
- [UI audit](docs/ANDROID_UI_AUDIT.md)
- [Editor verification matrix](EDITOR_VERIFICATION_MATRIX.md)
- [Implementation and verification report](IMPLEMENTATION_REPORT.md)

## Development roadmap

The next milestones focus on improving the existing product rather than accumulating features without verification.

| Milestone | Focus |
| :--- | :--- |
| 01 / Baseline | Repeatable builds, CI and dependency inventory |
| 02 / Project experience | Project identity, import, persistence and recovery |
| 03 / Timeline | Touch gestures, precision editing and history |
| 04 / Captions | Timing accuracy, styles and synchronization |
| 05 / Audio & visuals | Mixing, effects, transitions and preview parity |
| 06 / Export | Output metadata, reliability and Gallery acceptance |
| 07 / Product polish | UI consistency, accessibility and device performance |
| 08 / Release readiness | Regression coverage, signing, asset rights and distribution |

[Development plan](docs/DEVELOPMENT_PLAN.md) · [Detailed roadmap](ROADMAP_STATUS.md) · [Changelog](CHANGELOG.md)

## Development history and collaboration

CutPro is an academic project under active development. The initial repository history was reconstructed from available development snapshots in December 2026; it does not recreate the original chronological Git history. Read the [archive provenance](docs/ARCHIVE_IMPORT.md) for the source inventory and limitations.

New work is tracked through meaningful commits, issues, tests and pull requests. The development branch feeds the protected main branch through review and required checks.

[Report a bug](https://github.com/farazkhan-lab/CutPro/issues/new?template=bug_report.md) · [Request a feature](https://github.com/farazkhan-lab/CutPro/issues/new?template=feature_request.md) · [Contributing guide](CONTRIBUTING.md)

## Licensing and distribution

No blanket open-source license has been selected for CutPro. Public visibility does not itself grant redistribution rights. Third-party packages, native binaries, model weights and assets remain subject to their respective terms. Review [dependency and licensing evidence](DEPENDENCIES_AND_LICENSES.md) before distributing binaries or reusing assets. Production signing and release clearance remain pending.

---

<div align="center">

  <img src="assets/cutpro.png" alt="CutPro" width="44" />

  <strong>CutPro · Make every frame count.</strong>

  Designed and developed by <a href="https://github.com/farazkhan-lab"><strong>Muhammad Faraz Khan</strong></a>.

  <a href="https://github.com/farazkhan-lab/CutPro">Repository</a> &nbsp;·&nbsp;
  <a href="https://github.com/farazkhan-lab/CutPro/issues">Issues</a> &nbsp;·&nbsp;
  <a href="https://github.com/farazkhan-lab/CutPro/commits/develop/">Development history</a>

</div>
