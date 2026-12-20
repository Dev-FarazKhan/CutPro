# Latest CutPro ZIP versus GitHub `main` — verification record

**Checked:** 20 December 2026  
**Source ZIP:** `CutPro_Latest_20261220_111438.zip`  
**ZIP SHA-256:** `2a928b84e4ad2afa33583a00b9905078907398f295ba3963d85444546a2ee325`  
**GitHub main snapshot checked:** `dc7dc19669f9c176fd7688b278492d706547f757` (before this audit PR).

## What is actually synchronized

The archive contains **1,993 file entries** (excluding ZIP directory entries). File paths inside the Windows-built archive use backslashes. We normalized path separators before comparing **Git blob SHA-1** hashes (including Git's `blob <size>\\0` prefix) against a complete GitHub recursive tree.

| Scope | Check | Result |
|---|---|---|
| `assets/` | 28 PNG/JPEG/MP4/model/license files | **28/28 exact, byte-for-byte** |
| `android/app/src/main/` (excluding vendored third-party files) | 32 app-owned source, resources, AI notices and asset files | **32/32 exact, byte-for-byte** |
| `docs/` | 17 Markdown/screenshots/SVG files | **17/17 match after CRLF-to-LF normalization**; binary screenshots also match exactly |
| `.github/ISSUE_TEMPLATE/`, `.github/pull_request_template.md` | Three templates | **3/3 match after CRLF-to-LF normalization** |
| `lib/` | 54 archive source paths | All paths present; the GitHub versions have subsequent feature and safety changes |
| `test/` | 76 archive test paths | All paths present; GitHub also has additional regressions |

Representative Git blob evidence: `assets/templates/starter.mp4` = `7c1b647968cb6b`; `android/app/src/main/kotlin/com/example/cutpro/OfflineCaptionChannel.kt` = `4970a38642e2f5`; `docs/ARCHIVE_IMPORT.md` (normalized) = `2437ab35cb53f9`. The hashes shown here are shortened for readability; the CLI uses full hashes.

## Expected differences — do not blindly overwrite

- Since the archive snapshot, PRs #20–#22 added motion interpolation, timed looks, and separate timeline layer rows, including regression tests. Keep the reviewed GitHub implementations.
- The GitHub README and changelog have additional reviewed documentation; the latest ZIP's versions must **not** replace them without a textual review.
- `.github/workflows/cutpro-checks.yml` includes later CI improvements (including an Android debug APK compile check) absent from the ZIP.
- Reports such as `ROADMAP_STATUS.md` and `PHYSICAL_DEVICE_ACCEPTANCE.md` contain project evidence; closing GitHub issues based on owner reports is **not** physical-device testing or redistribution clearance.

## Deliberately excluded files

Do **not** import `ios/Flutter/ephemeral/flutter_native_integration.env`, `macos/Flutter/ephemeral/flutter_native_integration.env`, `android/.kotlin/` state, IDE metadata, generated plugin registrants, secret Firebase configuration, signing keys, `.env*`, build outputs, caches, or SDK machine paths. Archive presence alone is not a reason to track these files. No binary dependency was refreshed without verification.

## Reproduce a full archive comparison

Generate a GitHub tree JSON locally (the repository is public) and use the added read-only script:

```bash
gh api 'repos/Dev-FarazKhan/CutPro/git/trees/main?recursive=1' > main-tree.json
python3 tool/audit_source_archive.py \
  --archive CutPro_Latest_20261220_111438.zip \
  --tree-json main-tree.json \
  --report-json zip-diff.json
```

The script returns nonzero when it sees missing/different source files or unsafe/duplicate paths, and classifies private/generated entries without extracting or uploading their contents. The audit report JSON is **local only**; review it before sharing. This record verifies the scopes listed above, **not** that every Android/iOS/native/platform path has been semantically reviewed or that the project is production-ready. Commit targets are not verification criteria.
