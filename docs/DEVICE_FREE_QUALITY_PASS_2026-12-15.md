# Device-free quality pass — 15 December 2026

This branch contains source-level fixes and automated regression coverage. No Android device was connected or used for this pass. The assertions are new verification targets, not recorded passing results.

## Changes under review

- Timeline: normalize unordered blocked intervals and align constant-speed scrubbing with duration limits; verify trim bounds, reverse playback and source replacement.
- Speed and motion: handle an empty curve as identity; check rate limits, keyframe ordering, hold interpolation and pose boundaries.
- Captions and text: validate payloads and fallback behavior; verify highlight timing, template preservation, active windows and rejection of blank or invalid overlays.
- Audio and visual layers: reject non-finite or non-positive tempo; check fades, extracted source offsets, overlay source exclusivity and frame selection.
- Render and export: reject invalid frame rates and ranges, negative storage inputs and non-finite progress; check cancellation, crop validation, stream selection, LUT parsing and color effects.
- Project persistence: create missing draft directories; check backup recovery, save ordering, user isolation and serialized track flags.

## Reproduce the verification without a phone

From the project root with the pinned Flutter SDK and dependencies available:

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
```

The GitHub Actions workflow installs FFmpeg for media regression tests. See [CutPro checks](../.github/workflows/cutpro-checks.yml).

For failures, retain the exact test name and output; fix the cause or revise an incorrect assertion before merging. Do not mark the tests passed solely because the files were committed.

## Still required on Android

- Install the reviewed APK with the correct signing identity.
- Verify project import, preview, audio playback and caption generation.
- Compare representative rendered files with preview behavior.
- Confirm actual Gallery publication and device storage/error handling.

See [device smoke plan](ANDROID_SMOKE_TEST_PLAN.md) and [verification matrix](../EDITOR_VERIFICATION_MATRIX.md). No new physical-device results or release claims are recorded here.
