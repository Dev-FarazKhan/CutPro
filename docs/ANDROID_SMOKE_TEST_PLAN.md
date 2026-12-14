# Android smoke and acceptance test plan

Baseline: developer-reported Android 17 (API 37) handset, Flutter 3.47.4, successful local analysis and debug APK build on 2026-12-14. Test cases below are proposed, not passing results. Use short synthetic or licensed clips, and do not commit private media, credentials or the APK.

| ID | Scenario | Acceptance criteria |
| --- | --- | --- |
| A01 | Launch and guest access | Launch without crash; guest enters home; restart behavior is documented. |
| A02 | Account | Test sign in, Google, reset and sign out with a dedicated test account. No credentials in evidence. |
| A03 | Import | Import two distinct clips and verify duration, thumbnail and cancellation. |
| A04 | Persistence | Rename, save, reopen and restart; edits retained and independent projects retain unique identity. |
| A05 | Timeline | Trim, split, duplicate, reorder and undo/redo; verify resulting duration and positions. |
| A06 | Text | Add, style, drag and resize a text layer; reopen and export with matching placement. |
| A07 | Captions | Transcribe a short English and Urdu reference clip; review timing and compare preview/export; document timing errors. |
| A08 | Effects and adjustments | Apply and reset each selected effect and compare output frames and intended ranges. |
| A09 | Audio and speed | Check mute, volume, speed and pitch behavior; compare expected duration and audio sync. |
| A10 | Transitions and keyframes | Use adjacent clips; verify availability, interpolation and exported result. |
| A11 | Export and Gallery | Export a 10–15 second clip at 1080p/30 fps; verify output file, playback, dimensions, duration, frame rate and audio. Repeat other supported configurations separately. |
| A12 | Recovery | Exercise cancel, low storage and missing media safely; preserve original projects. |

Record each test: commit SHA, APK build type, OS/device model, input provenance, steps, expected/actual results, pass/fail/blocked, and follow-up issue. Keep results separate from this plan. See PHYSICAL_DEVICE_ACCEPTANCE.md and EDITOR_VERIFICATION_MATRIX.md for prior records.
