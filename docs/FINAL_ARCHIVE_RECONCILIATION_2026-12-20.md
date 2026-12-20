# Final source-archive reconciliation — CutPro

**Compared:** 20 December 2026  
**Local snapshot:** `CutPro_Latest_20261220_111438.zip`  
**SHA-256:** `2a928b84e4ad2afa33583a00b9905078907398f295ba3963d85444546a2ee325`  
**GitHub reference:** `main` at `5a4635499f28482c95dc18f7e8aa1d8643fbcb61` (179 commits at the time of comparison)  
**Goal:** Confirm that all eligible original project files are present, without replacing post-archive fixes, generated files or private configuration.

## Result: 1,993 ZIP files reconciled

All **1,973 shareable source, test, documentation, tool and asset entries** from the ZIP have a corresponding path in GitHub `main`. The **20 excluded entries** are listed below; they are IDE, Flutter-generated or machine-specific files and should not be uploaded. All comparisons used normalized Windows ZIP path separators, the Git blob hash format and a nontruncated GitHub recursive tree.

| Classification | ZIP file entries | Explanation |
|---|---:|---|
| Exact binary/raw Git blob SHA match | **1,883** | Content byte-for-byte present |
| Matches after CRLF-to-LF normalization | **49** | Windows vs repository line endings only |
| Path exists but contents differ | **41** | GitHub has subsequent code, test, workflow and documentation changes; do not overwrite blindly |
| Intentionally excluded local/generated | **20** | No repository upload required |
| **Missing eligible ZIP paths** | **0** | No absent project source/test/asset path |
| **Total** | **1,993** | Matches the ZIP's file-entry inventory |

### Exact platform and asset coverage

The following entire tracked platform and asset scopes have matching **Git blob SHA-1 values per file** between the local ZIP and GitHub. Matching canonical sorted path/SHA diagnostic FNV-1a fingerprints and counts were independently compared; generated paths are excluded.

| Directory | Verified exact files | Path/SHA fingerprint (64-bit FNV-1a) |
|---|---:|---|
| `android/` | 1,676 | `0e7f6ef398be16a5` |
| `ios/` | 40 | `24295c6e354ea8cd` |
| `macos/` | 28 | `57c0552e06ffc321` |
| `linux/` | 10 | `e438c48e4d000f90` |
| `windows/` | 18 | `d5ff297bf2c9bd82` |
| `web/` | 7 | `4caffbaeec41f3bf` |
| `assets/` | 28 | `24b7de8ec55470d1` |
| **Total** | **1,807** | No platform or asset reupload needed |

### Non-platform path reconciliation

| Scope | Exact | Line-endings-only | Existing path with different content | Excluded | Original ZIP files |
|---|---:|---:|---:|---:|---:|
| `lib/` | 33 | 2 | 19 | 0 | 54 |
| `test/` | 31 | 31 | 14 | 0 | 76 |
| `docs/` | 5 | 11 | 1 | 0 | 17 |
| `.github/` | 0 | 3 | 1 | 0 | 4 |
| `tool/` | 1 | 0 | 0 | 0 | 1 |
| Repository root | 6 | 2 | 6 | 2 | 16 |
| Platform/assets (above) | 1,807 | 0 | 0 | 18 | 1,825 |
| **Total** | **1,883** | **49** | **41** | **20** | **1,993** |

Some newer GitHub-side files are **not in the original ZIP**, including additional regression tests, ZIP audit tooling and a later source-verification report; they are intentional additions and must not be deleted.

### Files that differ and need cautious, semantic review

Original source paths that exist on `main` but whose contents differ from the ZIP:

```text
lib/audio_mix.dart
lib/clip_render_filters.dart
lib/editor_models.dart
lib/export_frame_rate.dart
lib/export_workspace.dart
lib/gallery_export_service.dart
lib/offline_caption_data.dart
lib/project_store.dart
lib/render_job.dart
lib/rendered_video_verifier.dart
lib/silence_ranges.dart
lib/speed_curve.dart
lib/speed_steps.dart
lib/srt_captions.dart
lib/timeline_caption_audio.dart
lib/timeline_editor_screen.dart
lib/timeline_media.dart
lib/timeline_range_edit.dart
lib/video_timeline.dart
```

Fourteen original regression test files likewise differ: `caption_payload_validation_test.dart`, `caption_word_fallback_test.dart`, `export_frame_rate_test.dart`, `export_stream_selection_test.dart`, `finger_editing_test.dart`, `project_recovery_test.dart`, `render_progress_state_test.dart`, `render_resource_test.dart`, `render_storage_reservation_test.dart`, `speed_identity_test.dart`, `timed_look_test.dart`, `timeline_caption_audio_test.dart`, `timeline_range_edit_test.dart`, and `video_timeline_test.dart`. The eight other differences are `docs/ARCHIVE_IMPORT.md`, `.github/workflows/cutpro-checks.yml`, `CHANGELOG.md`, `EDITOR_VERIFICATION_MATRIX.md`, `IMPLEMENTATION_REPORT.md`, `PHYSICAL_DEVICE_ACCEPTANCE.md`, `README.md`, and `ROADMAP_STATUS.md` (**eight** documentation/workflow paths; together with 19 source and 14 tests, **41**). These are **content differences**, not missing uploads. Preserve the reviewed CI, safety fixes and feature additions from PRs #20–#26.

### Exactly 20 excluded entries

```text
.flutter-plugins-dependencies
cutpro.iml
android/cutpro_android.iml
android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java
ios/Flutter/flutter_export_environment.sh
ios/Flutter/Generated.xcconfig
ios/Runner/GeneratedPluginRegistrant.h
ios/Runner/GeneratedPluginRegistrant.m
ios/Flutter/ephemeral/.swift_pm.lock
ios/Flutter/ephemeral/flutter_lldbinit
ios/Flutter/ephemeral/flutter_lldb_helper.py
ios/Flutter/ephemeral/flutter_native_integration.env
ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Package.swift
ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Sources/FlutterGeneratedPluginSwiftPackage/FlutterGeneratedPluginSwiftPackage.swift
macos/Flutter/ephemeral/.swift_pm.lock
macos/Flutter/ephemeral/Flutter-Generated.xcconfig
macos/Flutter/ephemeral/flutter_export_environment.sh
macos/Flutter/ephemeral/flutter_native_integration.env
macos/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Package.swift
macos/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage/Sources/FlutterGeneratedPluginSwiftPackage/FlutterGeneratedPluginSwiftPackage.swift
```

The archive contains no duplicate canonical path or path-traversal name. A limited scan for recognizable private keys, GitHub credentials, Firebase API-key shapes and AWS secret assignments found no matches in text source files. **This scan is not a security guarantee.** Private configuration, service credentials, signing keys and generated machine files should remain outside Git.

## Validation and important limits

The latest pre-report `main` GitHub Actions run [#50600765202](https://github.com/Dev-FarazKhan/CutPro/actions/runs/50600765202) completed successfully; it covers the configured repository hygiene, Flutter analysis/regression tests and Android debug build, **not** device acceptance or production release signing. GitHub Issues being marked closed on the owner's report is not equivalent to independent Android hardware or license verification.

**Conclusion:** Nothing from the eligible original ZIP is missing by path. Re-uploading it wholesale would overwrite newer GitHub code, docs and CI. The 41 content differences require change-by-change semantic judgment, not blind ZIP replacement. This is an **archive presence/comparison audit**, not a claim that all original and current behavior is functionally identical or that distribution is cleared.

Reproduce with [the read-only ZIP auditor](../tool/audit_source_archive.py), [prior evidence](ZIP_SYNC_VERIFICATION_2026-12-20.md) and GitHub's `git/trees/main?recursive=1` API. For deterministic comparison, use the recorded base commit SHA rather than a future moving `main` branch.
