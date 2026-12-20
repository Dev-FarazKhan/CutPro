# Latest CutPro ZIP versus GitHub `main` — verification record

**Checked:** 20 December 2026  
**Source ZIP:** `CutPro_Latest_20261220_111438.zip`  
**ZIP SHA-256:** `2a928b84e4ad2afa33583a00b9905078907398f295ba3963d85444546a2ee325`  
**GitHub main snapshot checked:** `dc7dc19669f9c176fd7688b278492d706547f757` (before this audit PR).

## What is actually synchronized

The archive contains **1,993 file entries** (excluding ZIP directory entries). File paths inside the Windows-built archive use backslashes. We normalized path separators before comparing **Git blob SHA-1** hashes (including Git's `blob <size>\\0` prefix) against a complete GitHub recursive tree.

| Scope | Compared ZIP files | Match against GitHub `main` |
|---|---:|---|
| `android/` | 1,676 tracked files (including 1,631 vendored Whisper/ggml files) | **Exact raw Git blob hashes** after excluding 2 generated local files |
| `ios/` | 40 tracked files | **Exact raw Git blob hashes**; 10 generated Flutter files excluded |
| `macos/` | 28 tracked files | **Exact raw Git blob hashes**; 6 Flutter `ephemeral/` files excluded |
| `windows/` | 18 tracked files | **Exact raw Git blob hashes** |
| `linux/` | 10 tracked files | **Exact raw Git blob hashes** |
| `web/` | 7 tracked files | **Exact raw Git blob hashes** |
| `assets/` | 28 project assets | **Exact raw Git blob hashes** |
| `docs/` | 17 documentation/screenshots/SVG files | **Match after Windows CRLF-to-LF normalization**; binary screenshots are exact |
| Three GitHub issue/PR templates | 3 files | **Match after CRLF-to-LF normalization** |
| `lib/` | 54 archive source paths | All paths present; GitHub versions include later features/safety fixes |
| `test/` | 76 archive test paths | All present; GitHub also contains additional tests |

Comparison method: for each platform scope, paths and Git blob SHA-1 values were sorted and aggregated into a 64-bit FNV-1a diagnostic fingerprint. Counts and fingerprints matched exactly between the normalized ZIP path list and GitHub's complete recursive tree. The fingerprint is a compact cross-check, **not** a cryptographic replacement for the underlying Git blob hashes. Excluded files are local generated artifacts, not application source.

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

The script returns nonzero when it sees missing/different source files or unsafe/duplicate paths, and classifies private/generated entries without extracting or uploading their contents. The audit report JSON is **local only**; review it before sharing. This record verifies the listed **platform files and assets by content-addressed hashes**, not that all `lib/` and `test/` differences are semantically reconciled or that the project is production-ready. Content equality also cannot prove licensing, secure credentials, or real-device behavior. Commit targets are not verification criteria.
