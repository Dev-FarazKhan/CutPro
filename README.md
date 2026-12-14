# CutPro

**Android video editing studio built with Flutter and Dart.**

![Platform](https://img.shields.io/badge/platform-Android-3DDC84)
![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B)
![Status](https://img.shields.io/badge/status-in%20development-orange)

## About

CutPro is an academic mobile video editing project by Muhammad Faraz Khan. It brings media management, timeline-based editing and video rendering into one workspace.

## Development scope

The supplied development snapshots contain implementations for:

- Email and Google authentication, guest mode and local project management.
- Media import, timeline editing, trimming, transitions, speed controls and keyframes.
- Text, captions, visual overlays, audio mixing and export configuration.
- Offline speech recognition, image segmentation and noise reduction.
- Editable starter templates and rendered video verification.

Features are under development. Physical-device acceptance, caption accuracy, export performance and distribution checks are not yet complete. The repository is being populated from existing development snapshots; the descriptions above are not claims that all features are production-ready.

## Technology

Flutter • Dart • Kotlin • Android NDK / C++ • Firebase • FFmpeg • Whisper.cpp • LiteRT

## Local setup

Once source import is complete, install Flutter and the Android SDK, configure your own Firebase Android application, run `flutter pub get`, and use `flutter analyze`, `flutter test` and `flutter run` as appropriate. Native AI artifacts and Android NDK/CMake requirements must also be available. Firebase configuration and signing secrets are deliberately not published.

## Development history

Earlier work is being imported from available source archives. Reconstructed commits will use their actual import dates and will not be presented as original historical commits. Future changes will be recorded as they occur.

## Licensing

No blanket open-source license has been selected for CutPro. Third-party components retain their respective licenses and notices. Review the dependency licensing evidence before distributing binaries.

**Developer:** [Muhammad Faraz Khan](https://github.com/farazkhan-lab)

## Android screenshots

[View the Android screenshot gallery](docs/screenshots/README.md). These are baseline captures, not proof that all current features pass device testing.
